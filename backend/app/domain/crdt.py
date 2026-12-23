from collections.abc import Sequence

from app.domain.models import CefrLevel, UserDomainModel, VocabItemDomainModel
from app.domain.rounding import clamp_int, ensure_utc


def _tie_break_updated_or_repetition(
    local: VocabItemDomainModel,
    remote: VocabItemDomainModel,
) -> VocabItemDomainModel:
    if local.updated_at_utc is not None and remote.updated_at_utc is not None:
        local_ts = ensure_utc(local.updated_at_utc)
        remote_ts = ensure_utc(remote.updated_at_utc)
        if local_ts > remote_ts:
            return local
        if remote_ts > local_ts:
            return remote
    elif local.updated_at_utc is not None:
        return local
    elif remote.updated_at_utc is not None:
        return remote
    return local if local.repetition >= remote.repetition else remote


def _resolve_vocab_winner(
    local: VocabItemDomainModel,
    remote: VocabItemDomainModel,
) -> VocabItemDomainModel:
    if local.last_reviewed_at_utc is not None and remote.last_reviewed_at_utc is not None:
        local_rev = ensure_utc(local.last_reviewed_at_utc)
        remote_rev = ensure_utc(remote.last_reviewed_at_utc)
        if local_rev > remote_rev:
            return local
        if remote_rev > local_rev:
            return remote
        return _tie_break_updated_or_repetition(local, remote)
    if local.last_reviewed_at_utc is not None:
        return local
    if remote.last_reviewed_at_utc is not None:
        return remote
    return _tie_break_updated_or_repetition(local, remote)


class CrdtStateMerger:
    def merge_user_state(
        self,
        *,
        local: UserDomainModel,
        remote: UserDomainModel,
        xp_delta_from_offline: int | None = None,
        gems_delta_from_offline: int | None = None,
    ) -> UserDomainModel:
        merged_streak = max(local.current_streak, remote.current_streak)
        merged_longest_streak = max(local.longest_streak, remote.longest_streak, merged_streak)

        if xp_delta_from_offline is not None:
            merged_total_xp = remote.total_xp + xp_delta_from_offline
        else:
            merged_total_xp = max(local.total_xp, remote.total_xp)

        if gems_delta_from_offline is not None:
            merged_gems = remote.gems + gems_delta_from_offline
        else:
            merged_gems = max(local.gems, remote.gems)

        elo_base = (
            local
            if local.calibration_exercises_completed >= remote.calibration_exercises_completed
            else remote
        )

        merged_interests = tuple(dict.fromkeys([*local.interests, *remote.interests]))

        effective_last_played = local.latest_played_date(remote)

        merged_freezes = clamp_int(max(local.streak_freezes, remote.streak_freezes), 0, 2)

        return elo_base.copy_with(
            total_xp=merged_total_xp,
            gems=merged_gems,
            current_streak=merged_streak,
            longest_streak=merged_longest_streak,
            last_played_date=effective_last_played,
            streak_freezes=merged_freezes,
            interests=merged_interests,
            current_level=CefrLevel.from_elo(elo_base.elo_rating),
        )

    def merge_vocab_items(
        self,
        *,
        local_items: Sequence[VocabItemDomainModel],
        remote_items: Sequence[VocabItemDomainModel],
    ) -> list[VocabItemDomainModel]:
        local_map: dict[str, VocabItemDomainModel] = {item.id: item for item in local_items}
        remote_map: dict[str, VocabItemDomainModel] = {item.id: item for item in remote_items}
        all_ids = dict.fromkeys([*local_map, *remote_map])

        merged: list[VocabItemDomainModel] = []
        for item_id in all_ids:
            local = local_map.get(item_id)
            remote = remote_map.get(item_id)
            if local is None and remote is not None:
                merged.append(remote)
                continue
            if remote is None and local is not None:
                merged.append(local)
                continue
            if local is None or remote is None:
                continue

            winner = _resolve_vocab_winner(local, remote)
            is_any_leech = local.is_leech or remote.is_leech
            max_lapse = max(local.lapse_count, remote.lapse_count)
            merged.append(winner.copy_with(is_leech=is_any_leech, lapse_count=max_lapse))

        return merged
