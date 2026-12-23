from typing import Annotated

from uuid import UUID

from fastapi import APIRouter, Body, Query, status

from app.api.dependencies import AppSettings, AuthUser, Db, MutationKey
from app.application import economy_service
from app.schemas.economy import (
    ClaimQuestResponse,
    EconomyBalanceResponse,
    EconomyLedgerListResponse,
    HeartRegenRequest,
    HeartRegenResponse,
    LeagueLeaderboardResponse,
    QuestListResponse,
    ShopPurchaseResponse,
)

router = APIRouter(prefix="/api/v1/economy", tags=["Economy"])


@router.get(
    "/balance",
    status_code=status.HTTP_200_OK,
    operation_id="getEconomyBalance",
    response_model=EconomyBalanceResponse,
)
async def get_economy_balance_route(
    conn: Db,
    principal: AuthUser,
) -> EconomyBalanceResponse:
    return await economy_service.get_economy_balance(conn, principal=principal)


@router.get(
    "/ledger",
    status_code=status.HTTP_200_OK,
    operation_id="listEconomyLedger",
    response_model=EconomyLedgerListResponse,
)
async def list_economy_ledger_route(
    conn: Db,
    principal: AuthUser,
    limit: Annotated[int, Query(ge=1, le=200)] = 50,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> EconomyLedgerListResponse:
    return await economy_service.list_economy_ledger(
        conn,
        principal=principal,
        limit=limit,
        offset=offset,
    )


@router.post(
    "/hearts/regen",
    status_code=status.HTTP_200_OK,
    operation_id="evaluateHeartRegen",
    response_model=HeartRegenResponse,
)
async def evaluate_heart_regen_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
    body: Annotated[HeartRegenRequest | None, Body()] = None,
) -> HeartRegenResponse:
    return await economy_service.evaluate_heart_regen(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.post(
    "/shop/hearts",
    status_code=status.HTTP_200_OK,
    operation_id="purchaseHeartRefill",
    response_model=ShopPurchaseResponse,
)
async def purchase_heart_refill_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ShopPurchaseResponse:
    return await economy_service.purchase_heart_refill(
        conn,
        settings=settings,
        principal=principal,
        mutation_key=mutation_key,
    )


@router.post(
    "/shop/streak-freeze",
    status_code=status.HTTP_200_OK,
    operation_id="purchaseStreakFreeze",
    response_model=ShopPurchaseResponse,
)
async def purchase_streak_freeze_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ShopPurchaseResponse:
    return await economy_service.purchase_streak_freeze(
        conn,
        settings=settings,
        principal=principal,
        mutation_key=mutation_key,
    )


@router.get(
    "/quests",
    status_code=status.HTTP_200_OK,
    operation_id="listQuests",
    response_model=QuestListResponse,
)
async def list_quests_route(
    conn: Db,
    principal: AuthUser,
) -> QuestListResponse:
    return await economy_service.list_quests(conn, principal=principal)


@router.post(
    "/quests/{quest_id}/claim",
    status_code=status.HTTP_200_OK,
    operation_id="claimQuestReward",
    response_model=ClaimQuestResponse,
)
async def claim_quest_reward_route(
    quest_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ClaimQuestResponse:
    return await economy_service.claim_quest_reward(
        conn,
        settings=settings,
        principal=principal,
        quest_id=quest_id,
        mutation_key=mutation_key,
    )


@router.get(
    "/league",
    status_code=status.HTTP_200_OK,
    operation_id="getLeagueLeaderboard",
    response_model=LeagueLeaderboardResponse,
)
async def get_league_leaderboard_route(
    conn: Db,
    principal: AuthUser,
) -> LeagueLeaderboardResponse:
    return await economy_service.get_league_leaderboard(conn, principal=principal)
