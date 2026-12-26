from collections.abc import Callable, Sequence
from datetime import UTC, datetime
from typing import Final
from uuid import UUID
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from app.application import encode_model, model_decoder
from app.application.context import Principal
from app.config import Settings
from app.domain.rounding import ensure_utc
from app.domain.time_utils import is_valid_iana_timezone
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import push_repo
from app.infrastructure.push import FcmClient, FcmSendResult, PushMessage
from app.schemas.common import PushPlatform
from app.schemas.notifications import (
    PushDeviceResponse,
    PushDispatchResponse,
    RegisterPushDeviceRequest,
)

_STREAK_PUSH_HOUR_START: Final[int] = 19
_STREAK_PUSH_HOUR_END: Final[int] = 21
_SRS_MORNING_HOUR_START: Final[int] = 10
_SRS_MORNING_HOUR_END: Final[int] = 12
_SRS_EVENING_HOUR_START: Final[int] = 18
_SRS_EVENING_HOUR_END: Final[int] = 20
_SRS_DUE_THRESHOLD: Final[int] = 3


def _build_device_response(row: push_repo.PushDeviceRow) -> PushDeviceResponse:
    return PushDeviceResponse(
        id=row.id,
        device_fingerprint=row.device_fingerprint,
        platform=PushPlatform(row.platform),
        locale=row.locale,
        notifications_enabled=row.notifications_enabled,
        updated_at=row.updated_at,
    )


async def register_push_device(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: RegisterPushDeviceRequest,
    mutation_key: UUID,
) -> PushDeviceResponse:
    async def _execute() -> PushDeviceResponse:
        row = await push_repo.upsert_push_device(
            conn,
            user_id=principal.user_id,
            device_fingerprint=request_body.device_fingerprint,
            platform=request_body.platform.value,
            fcm_token=request_body.fcm_token,
            locale=request_body.locale,
            notifications_enabled=request_body.notifications_enabled,
        )
        return _build_device_response(row)

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:push:register",
        key=mutation_key,
        operation="registerPushDevice",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(PushDeviceResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value


async def unregister_push_device(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    device_fingerprint: str,
    mutation_key: UUID,
) -> None:
    cleaned_fp = device_fingerprint.strip()

    async def _execute() -> None:
        await push_repo.delete_push_device(
            conn,
            user_id=principal.user_id,
            device_fingerprint=cleaned_fp,
        )

    await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:push:unregister",
        key=mutation_key,
        operation="unregisterPushDevice",
        payload={"device_fingerprint": cleaned_fp},
        execute=_execute,
        encode=lambda _: b"",
        decode=lambda _: None,
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )


async def send_user_push_notification(
    conn: DbConnection,
    *,
    settings: Settings,
    user_id: UUID,
    message: PushMessage,
    client: FcmClient | None = None,
) -> FcmSendResult:
    devices = await push_repo.list_active_user_push_devices(conn, user_id=user_id)
    if not devices:
        return FcmSendResult(sent=0, failed=0, invalid_tokens=())
    fcm_client = client if client is not None else FcmClient(settings)
    return await fcm_client.send_to_tokens([device.fcm_token for device in devices], message)


def _resolve_local_datetime(now_utc: datetime, tz_name: str) -> datetime:
    utc_now = ensure_utc(now_utc)
    if is_valid_iana_timezone(tz_name):
        try:
            return utc_now.astimezone(ZoneInfo(tz_name))
        except ZoneInfoNotFoundError, ValueError:
            pass
    return utc_now.astimezone(ZoneInfo("UTC"))


def _build_streak_message(lang: str, current_streak: int) -> PushMessage:
    if lang == "ru":
        return PushMessage(
            title="Сохраните серию занятий",
            body=(
                f"Ваша серия — {current_streak} дн. "
                "Пройдите короткий урок сегодня, чтобы не потерять её."
            ),
            data={"route": "/learn", "kind": "streak_risk"},
        )
    return PushMessage(
        title="Keep your streak alive",
        body=(
            f"You are on a {current_streak}-day streak. "
            "Finish a quick lesson today to keep it going."
        ),
        data={"route": "/learn", "kind": "streak_risk"},
    )


def _build_srs_message(lang: str, due_vocab_count: int) -> PushMessage:
    if lang == "ru":
        return PushMessage(
            title="Время повторить слова",
            body=(
                f"Ждут повторения: {due_vocab_count} карточек. "
                "Это займёт пару минут."
            ),
            data={"route": "/vocab/review", "kind": "srs_due"},
        )
    return PushMessage(
        title="Time to review your words",
        body=f"You have {due_vocab_count} vocabulary cards ready for review.",
        data={"route": "/vocab/review", "kind": "srs_due"},
    )


async def _send_localized_to_devices(
    client: FcmClient,
    devices: Sequence[push_repo.PushRecipientDevice],
    builder: Callable[[str], PushMessage],
) -> tuple[int, list[str]]:
    ru_tokens: list[str] = []
    en_tokens: list[str] = []
    for device in devices:
        if device.locale.strip().lower().startswith("ru"):
            ru_tokens.append(device.fcm_token)
        else:
            en_tokens.append(device.fcm_token)

    total_sent = 0
    invalid_tokens: list[str] = []
    for lang, tokens in (("ru", ru_tokens), ("en", en_tokens)):
        if not tokens:
            continue
        result = await client.send_to_tokens(tokens, builder(lang))
        total_sent += result.sent
        invalid_tokens.extend(result.invalid_tokens)
    return total_sent, invalid_tokens


def _is_srs_window(local_hour: int) -> bool:
    return (
        _SRS_MORNING_HOUR_START <= local_hour <= _SRS_MORNING_HOUR_END
        or _SRS_EVENING_HOUR_START <= local_hour <= _SRS_EVENING_HOUR_END
    )


async def _evaluate_push_candidate(
    conn: DbConnection,
    *,
    candidate: push_repo.PushDispatchCandidateRow,
    fcm_client: FcmClient,
    now_utc: datetime,
) -> tuple[int, int, list[str]]:
    local_dt = _resolve_local_datetime(now_utc, candidate.timezone)
    local_today = local_dt.date()
    local_hour = local_dt.hour

    streak_sent_count = 0
    srs_sent_count = 0
    invalid_tokens: list[str] = []

    streak_at_risk = (
        _STREAK_PUSH_HOUR_START <= local_hour <= _STREAK_PUSH_HOUR_END
        and candidate.current_streak > 0
        and (candidate.last_activity_date is None or candidate.last_activity_date < local_today)
        and candidate.last_streak_push_date != local_today
    )
    if streak_at_risk:
        sent, bad = await _send_localized_to_devices(
            fcm_client,
            candidate.devices,
            lambda lang: _build_streak_message(lang, candidate.current_streak),
        )
        invalid_tokens.extend(bad)
        if sent > 0:
            streak_sent_count = sent
            await push_repo.mark_streak_push_sent(
                conn,
                user_id=candidate.user_id,
                push_date=local_today,
            )

    srs_eligible = (
        streak_sent_count == 0
        and _is_srs_window(local_hour)
        and candidate.due_vocab_count >= _SRS_DUE_THRESHOLD
        and candidate.last_srs_push_date != local_today
    )
    if srs_eligible:
        sent, bad = await _send_localized_to_devices(
            fcm_client,
            candidate.devices,
            lambda lang: _build_srs_message(lang, candidate.due_vocab_count),
        )
        invalid_tokens.extend(bad)
        if sent > 0:
            srs_sent_count = sent
            await push_repo.mark_srs_push_sent(
                conn,
                user_id=candidate.user_id,
                push_date=local_today,
            )

    return streak_sent_count, srs_sent_count, invalid_tokens


async def dispatch_scheduled_notifications(
    conn: DbConnection,
    *,
    settings: Settings,
    client: FcmClient | None = None,
    now: datetime | None = None,
) -> PushDispatchResponse:
    effective_now = ensure_utc(now) if now is not None else datetime.now(UTC)
    fcm_client = client if client is not None else FcmClient(settings)
    candidates = await push_repo.list_push_dispatch_candidates(conn, now=effective_now)

    streak_pushes_sent = 0
    srs_pushes_sent = 0
    all_invalid_tokens: list[str] = []

    for candidate in candidates:
        streak_sent, srs_sent, bad_tokens = await _evaluate_push_candidate(
            conn,
            candidate=candidate,
            fcm_client=fcm_client,
            now_utc=effective_now,
        )
        streak_pushes_sent += streak_sent
        srs_pushes_sent += srs_sent
        all_invalid_tokens.extend(bad_tokens)

    invalid_tokens_removed = await push_repo.delete_push_devices_by_tokens(
        conn,
        tokens=all_invalid_tokens,
    )
    return PushDispatchResponse(
        evaluated_users=len(candidates),
        streak_pushes_sent=streak_pushes_sent,
        srs_pushes_sent=srs_pushes_sent,
        invalid_tokens_removed=invalid_tokens_removed,
    )
