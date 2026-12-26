from collections.abc import Mapping, Sequence
from datetime import UTC, datetime
from uuid import NAMESPACE_URL, UUID, uuid5

from app.application import (
    build_economy_balance,
    build_ledger_entry_response,
    encode_model,
    model_decoder,
    user_row_to_domain,
)
from app.application.context import Principal
from app.config import Settings
from app.domain.gamification import (
    HeartRegenEngine,
    LeagueLeaderboardCalculator,
    QuestProgressTracker,
    ShopEconomyEngine,
    StreakEvaluator,
)
from app.domain.models import LeaderboardEntry, LocalDate, QuestDomainModel
from app.domain.models import LeagueTier as DomainLeagueTier
from app.domain.models import LeagueZone as DomainLeagueZone
from app.domain.models import QuestActionType as DomainQuestActionType
from app.domain.time_clock import AntiCheatTimeValidator
from app.domain.time_utils import resolve_user_local_date
from app.errors import CatalogException
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import economy_repo, league_repo, lesson_repo, user_repo
from app.infrastructure.db.repositories.economy_repo import QuestRow
from app.infrastructure.db.repositories.league_repo import LeagueParticipantRow, LeagueRow
from app.infrastructure.db.repositories.user_repo import UserRow
from app.schemas.common import LeagueTier, LeagueZone, QuestActionType
from app.schemas.economy import (
    ClaimQuestResponse,
    EconomyBalanceResponse,
    EconomyLedgerListResponse,
    HeartRegenRequest,
    HeartRegenResponse,
    LeagueLeaderboardResponse,
    LeagueParticipantItem,
    QuestItemResponse,
    QuestListResponse,
    ShopPurchaseResponse,
)

_DB_TO_DOMAIN_QUEST_ACTION: dict[str, DomainQuestActionType] = {
    "earn_xp": DomainQuestActionType.earn_xp,
    "complete_lessons": DomainQuestActionType.complete_lessons,
    "perfect_answers": DomainQuestActionType.perfect_answers,
    "speak_words": DomainQuestActionType.speak_words,
}


def _build_quest_item(row: QuestRow) -> QuestItemResponse:
    return QuestItemResponse(
        id=row.id,
        action_type=QuestActionType(row.action_type),
        target_amount=row.target_amount,
        current_amount=row.current_amount,
        reward_gems=row.reward_gems,
        is_completed=row.is_completed,
        reward_claimed=row.reward_claimed,
        expires_at=row.expires_at,
    )


def rank_league_participants(
    participants: Sequence[LeagueParticipantRow],
    *,
    promotion_xp_threshold: int = 0,
) -> list[tuple[LeagueParticipantRow, int, LeagueZone]]:
    by_user_id = {str(p.user_id): p for p in participants}
    entries = [
        LeaderboardEntry(
            user_id=str(p.user_id),
            display_name=p.display_name,
            weekly_xp=p.weekly_xp,
            elo_rating=p.elo_rating,
            rank=p.rank if p.rank is not None else 1,
            zone=DomainLeagueZone(p.zone),
            last_activity_utc=p.last_activity_at,
        )
        for p in participants
    ]
    ranked = LeagueLeaderboardCalculator().rank_participants(
        entries,
        promotion_xp_threshold=promotion_xp_threshold,
    )
    result: list[tuple[LeagueParticipantRow, int, LeagueZone]] = []
    for entry in ranked[: LeagueLeaderboardCalculator.k_max_participants]:
        row = by_user_id[entry.user_id]
        result.append((row, entry.rank, LeagueZone(entry.zone.value)))
    return result


async def record_daily_activity_and_streak(
    conn: DbConnection,
    *,
    user: UserRow,
    xp_earned: int,
    mutation_key: UUID,
    reference_entity_type: str,
    reference_entity_id: UUID | None,
    now: datetime,
) -> None:
    local_date = resolve_user_local_date(now, user.timezone)
    lesson_local_date = LocalDate(local_date.year, local_date.month, local_date.day)
    streak_res = StreakEvaluator().evaluate_on_lesson_complete(
        user=user_row_to_domain(user),
        lesson_date=lesson_local_date,
    )
    if streak_res.freezes_used > 0:
        freeze_key = uuid5(NAMESPACE_URL, f"streak-freeze:{mutation_key}")
        await economy_repo.append_ledger_entry(
            conn,
            user_id=user.id,
            idempotency_key=freeze_key,
            operation_type="streak_freeze_consumed",
            streak_freezes_delta=-streak_res.freezes_used,
            reference_entity_type=reference_entity_type,
            reference_entity_id=reference_entity_id,
        )
    base_daily_xp = user.daily_xp_earned if user.last_activity_date == local_date else 0
    await user_repo.update_user_streak_and_activity(
        conn,
        user_id=user.id,
        daily_xp_earned=base_daily_xp + xp_earned,
        current_streak=streak_res.new_streak,
        longest_streak=streak_res.updated_user.longest_streak,
        last_activity_date=local_date,
    )


async def advance_quests_progress(
    conn: DbConnection,
    *,
    user_id: UUID,
    action_increments: Mapping[DomainQuestActionType, int],
    now: datetime,
    timezone: str = "UTC",
) -> None:
    quest_rows = await economy_repo.ensure_default_quests(
        conn,
        user_id=user_id,
        now=now,
        timezone=timezone,
    )
    tracker = QuestProgressTracker()
    local_date = resolve_user_local_date(now, timezone)
    today = LocalDate(local_date.year, local_date.month, local_date.day)
    for row in quest_rows:
        action = _DB_TO_DOMAIN_QUEST_ACTION.get(row.action_type)
        if action is None:
            continue
        amount = action_increments.get(action, 0)
        if amount <= 0:
            continue
        domain_quest = QuestDomainModel(
            id=str(row.id),
            title=row.action_type,
            action_type=action,
            target_amount=row.target_amount,
            current_amount=row.current_amount,
            reward_gems=row.reward_gems,
            is_claimed=row.reward_claimed,
            assigned_date=today,
        )
        updated = tracker.update_quest_progress(quest=domain_quest, action=action, amount=amount)
        if updated.current_amount != row.current_amount or updated.is_completed != row.is_completed:
            await economy_repo.update_quest_progress(
                conn,
                user_id=user_id,
                quest_id=row.id,
                current_amount=updated.current_amount,
                is_completed=updated.is_completed,
                reward_claimed=row.reward_claimed,
            )


async def _resolve_or_rotate_active_league(
    conn: DbConnection,
    *,
    user_id: UUID,
    now: datetime,
    allow_fresh_bronze: bool,
) -> LeagueRow | None:
    league = await league_repo.get_user_active_league(conn, user_id=user_id, now=now)
    if league is not None:
        return league
    expired = await league_repo.get_user_latest_expired_league(conn, user_id=user_id, now=now)
    next_tier = DomainLeagueTier.bronze
    if expired is not None:
        participants = await league_repo.list_league_participants(
            conn,
            league_id=expired.league.id,
        )
        ranked = rank_league_participants(
            participants,
            promotion_xp_threshold=expired.league.promotion_xp_threshold,
        )
        computed_zone = next(
            (zone.value for row, _, zone in ranked if row.user_id == user_id),
            expired.zone,
        )
        current_tier = DomainLeagueTier(expired.league.tier)
        next_tier = LeagueLeaderboardCalculator().compute_next_tier_for_user(
            current_tier=current_tier,
            zone=DomainLeagueZone(computed_zone),
        )
        if computed_zone == DomainLeagueZone.promotion.value and next_tier != current_tier:
            reward_gems = current_tier.promotion_reward_gems
            reward_key = uuid5(
                NAMESPACE_URL,
                f"league-promotion:{expired.league.id}:{user_id}",
            )
            already_paid = await economy_repo.has_ledger_entry(
                conn,
                user_id=user_id,
                idempotency_key=reward_key,
            )
            if reward_gems > 0 and not already_paid:
                await economy_repo.append_ledger_entry(
                    conn,
                    user_id=user_id,
                    idempotency_key=reward_key,
                    operation_type="quest_reward",
                    gems_delta=reward_gems,
                    reference_entity_type="league_promotion",
                    reference_entity_id=expired.league.id,
                )
    elif not allow_fresh_bronze:
        return None
    return await league_repo.join_active_league(
        conn,
        tier=next_tier.value,
        user_id=user_id,
        max_participants=LeagueLeaderboardCalculator.k_max_participants,
        now=now,
    )


async def add_xp_to_user_league(
    conn: DbConnection,
    *,
    user_id: UUID,
    xp_earned: int,
    now: datetime,
) -> None:
    if xp_earned <= 0:
        return
    league = await _resolve_or_rotate_active_league(
        conn,
        user_id=user_id,
        now=now,
        allow_fresh_bronze=True,
    )
    if league is None:
        return
    await league_repo.add_weekly_xp(
        conn,
        league_id=league.id,
        user_id=user_id,
        xp_delta=xp_earned,
        activity_at=now,
    )
    participants = await league_repo.list_league_participants(conn, league_id=league.id)
    ranked = rank_league_participants(
        participants,
        promotion_xp_threshold=league.promotion_xp_threshold,
    )
    await league_repo.update_participant_ranks(
        conn,
        league_id=league.id,
        rankings=[(row.user_id, rank, zone.value) for row, rank, zone in ranked],
    )


async def get_economy_balance(
    conn: DbConnection,
    *,
    principal: Principal,
) -> EconomyBalanceResponse:
    user = await user_repo.find_user(conn, user_id=principal.user_id)
    if user is None:
        raise CatalogException("USER_NOT_FOUND")
    return build_economy_balance(user)


async def list_economy_ledger(
    conn: DbConnection,
    *,
    principal: Principal,
    limit: int,
    offset: int,
) -> EconomyLedgerListResponse:
    rows, total = await economy_repo.list_ledger_entries(
        conn,
        user_id=principal.user_id,
        limit=limit,
        offset=offset,
    )
    return EconomyLedgerListResponse(
        entries=[build_ledger_entry_response(row) for row in rows],
        total=total,
    )


async def evaluate_heart_regen(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: HeartRegenRequest | None,
    mutation_key: UUID,
) -> HeartRegenResponse:
    body = request_body if request_body is not None else HeartRegenRequest()

    async def _execute() -> HeartRegenResponse:
        server_now = datetime.now(UTC)
        if body.client_timestamp is not None:
            validator = AntiCheatTimeValidator(
                initial_server_utc=server_now,
                initial_monotonic_ms=0,
                drift_tolerance_seconds=120,
            )
            snapshot = validator.evaluate_time(body.client_timestamp, 0)
            if snapshot.is_clock_tampered:
                raise CatalogException("CLOCK_TAMPERING_DETECTED")

        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")

        engine = HeartRegenEngine()
        updated_domain = engine.evaluate_heart_regeneration(
            user_row_to_domain(user),
            server_now,
        )
        hearts_restored = max(0, updated_domain.hearts - user.hearts)
        saved = await user_repo.update_user_hearts(
            conn,
            user_id=user.id,
            hearts=updated_domain.hearts,
            last_heart_regen_at=updated_domain.last_heart_regen_time_utc,
        )
        next_heart_in_seconds: int | None = None
        if saved.hearts < engine.max_hearts and saved.last_heart_regen_at is not None:
            next_at = saved.last_heart_regen_at + engine.regen_interval
            next_heart_in_seconds = max(0, int((next_at - server_now).total_seconds()))
        return HeartRegenResponse(
            hearts=saved.hearts,
            hearts_restored=hearts_restored,
            last_heart_regen_at=saved.last_heart_regen_at,
            next_heart_in_seconds=next_heart_in_seconds,
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:economy:hearts_regen",
        key=mutation_key,
        operation="evaluateHeartRegen",
        payload=body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(HeartRegenResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def purchase_heart_refill(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    mutation_key: UUID,
) -> ShopPurchaseResponse:
    async def _execute() -> ShopPurchaseResponse:
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        domain_user = user_row_to_domain(user)
        shop = ShopEconomyEngine()
        if domain_user.is_premium or domain_user.hearts >= 5:
            raise CatalogException("HEARTS_ALREADY_FULL")
        if not shop.can_purchase_heart_refill(domain_user):
            raise CatalogException("INSUFFICIENT_GEMS")

        entry = await economy_repo.append_ledger_entry(
            conn,
            user_id=user.id,
            idempotency_key=mutation_key,
            operation_type="shop_heart_refill",
            gems_delta=-shop.k_heart_refill_cost_gems,
        )
        updated_user = await user_repo.update_user_hearts(
            conn,
            user_id=user.id,
            hearts=5,
            last_heart_regen_at=None,
        )
        await lesson_repo.unfreeze_game_over_lessons(conn, user_id=user.id, new_hearts=5)
        return ShopPurchaseResponse(
            ledger_entry=build_ledger_entry_response(entry),
            balance=build_economy_balance(updated_user),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:economy:shop_hearts",
        key=mutation_key,
        operation="purchaseHeartRefill",
        payload={"item": "heart_refill"},
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ShopPurchaseResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def purchase_streak_freeze(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    mutation_key: UUID,
) -> ShopPurchaseResponse:
    async def _execute() -> ShopPurchaseResponse:
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        domain_user = user_row_to_domain(user)
        shop = ShopEconomyEngine()
        if domain_user.streak_freezes >= shop.k_max_streak_freezes:
            raise CatalogException("STREAK_FREEZE_LIMIT_REACHED")
        if not shop.can_purchase_streak_freeze(domain_user):
            raise CatalogException("INSUFFICIENT_GEMS")

        entry = await economy_repo.append_ledger_entry(
            conn,
            user_id=user.id,
            idempotency_key=mutation_key,
            operation_type="shop_streak_freeze",
            gems_delta=-shop.k_streak_freeze_cost_gems,
            streak_freezes_delta=1,
        )
        refreshed = await user_repo.find_user(conn, user_id=user.id)
        if refreshed is None:
            raise CatalogException("USER_NOT_FOUND")
        return ShopPurchaseResponse(
            ledger_entry=build_ledger_entry_response(entry),
            balance=build_economy_balance(refreshed),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:economy:shop_streak_freeze",
        key=mutation_key,
        operation="purchaseStreakFreeze",
        payload={"item": "streak_freeze"},
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ShopPurchaseResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def list_quests(
    conn: DbConnection,
    *,
    principal: Principal,
) -> QuestListResponse:
    now = datetime.now(UTC)
    rows = await economy_repo.list_quests(
        conn,
        user_id=principal.user_id,
        active_only=True,
        now=now,
    )
    if not rows:
        async with conn.transaction():
            user = await user_repo.find_user(
                conn,
                user_id=principal.user_id,
                for_update=True,
            )
            if user is None:
                raise CatalogException("USER_NOT_FOUND")
            rows = await economy_repo.ensure_default_quests(
                conn,
                user_id=principal.user_id,
                now=now,
                timezone=user.timezone,
            )
    return QuestListResponse(quests=[_build_quest_item(row) for row in rows])


async def claim_quest_reward(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    quest_id: UUID,
    mutation_key: UUID,
) -> ClaimQuestResponse:
    async def _execute() -> ClaimQuestResponse:
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        quest_row = await economy_repo.get_quest_by_id(
            conn,
            user_id=user.id,
            quest_id=quest_id,
            for_update=True,
        )
        now = datetime.now(UTC)
        if quest_row is None or quest_row.expires_at <= now:
            raise CatalogException("QUEST_NOT_FOUND")
        if quest_row.reward_claimed:
            raise CatalogException("QUEST_ALREADY_CLAIMED")
        if not quest_row.is_completed:
            raise CatalogException("QUEST_NOT_COMPLETED")

        action = _DB_TO_DOMAIN_QUEST_ACTION[quest_row.action_type]
        local_date = resolve_user_local_date(now, user.timezone)
        claim = QuestProgressTracker().claim_quest_reward(
            user=user_row_to_domain(user),
            quest=QuestDomainModel(
                id=str(quest_row.id),
                title=quest_row.action_type,
                action_type=action,
                target_amount=quest_row.target_amount,
                current_amount=quest_row.current_amount,
                reward_gems=quest_row.reward_gems,
                is_claimed=quest_row.reward_claimed,
                assigned_date=LocalDate(local_date.year, local_date.month, local_date.day),
            ),
        )
        if not claim.was_claimed:
            raise CatalogException("QUEST_NOT_COMPLETED")

        ledger_entry = await economy_repo.append_ledger_entry(
            conn,
            user_id=user.id,
            idempotency_key=mutation_key,
            operation_type="quest_reward",
            gems_delta=claim.reward_gems,
            reference_entity_type="quest",
            reference_entity_id=quest_row.id,
        )
        saved_quest = await economy_repo.update_quest_progress(
            conn,
            user_id=user.id,
            quest_id=quest_row.id,
            current_amount=quest_row.current_amount,
            is_completed=True,
            reward_claimed=True,
        )
        if saved_quest is None:
            raise CatalogException("QUEST_NOT_FOUND")
        updated_user = await user_repo.find_user(conn, user_id=user.id)
        if updated_user is None:
            raise CatalogException("USER_NOT_FOUND")
        return ClaimQuestResponse(
            quest=_build_quest_item(saved_quest),
            ledger_entry=build_ledger_entry_response(ledger_entry),
            balance=build_economy_balance(updated_user),
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:economy:quest_claim:{quest_id}",
        key=mutation_key,
        operation="claimQuestReward",
        payload={"quest_id": str(quest_id)},
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ClaimQuestResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def get_league_leaderboard(
    conn: DbConnection,
    *,
    principal: Principal,
) -> LeagueLeaderboardResponse:
    now = datetime.now(UTC)
    league = await league_repo.get_user_active_league(conn, user_id=principal.user_id, now=now)
    if league is None:
        async with conn.transaction():
            league = await _resolve_or_rotate_active_league(
                conn,
                user_id=principal.user_id,
                now=now,
                allow_fresh_bronze=False,
            )
    if league is None:
        raise CatalogException("LEAGUE_NOT_FOUND")
    participants = await league_repo.list_league_participants(conn, league_id=league.id)
    ranked = rank_league_participants(
        participants,
        promotion_xp_threshold=league.promotion_xp_threshold,
    )
    return LeagueLeaderboardResponse(
        league_id=league.id,
        tier=LeagueTier(league.tier),
        promotion_xp_threshold=league.promotion_xp_threshold,
        relegation_xp_threshold=league.relegation_xp_threshold,
        cycle_ends_at=league.cycle_ends_at,
        participants=[
            LeagueParticipantItem(
                user_id=row.user_id,
                display_name=row.display_name,
                weekly_xp=row.weekly_xp,
                rank=rank,
                zone=zone,
                last_activity_at=row.last_activity_at,
            )
            for row, rank, zone in ranked
        ],
    )
