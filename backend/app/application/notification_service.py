from uuid import UUID

from app.application import encode_model, model_decoder
from app.application.context import Principal
from app.config import Settings
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import push_repo
from app.infrastructure.push import FcmClient, FcmSendResult, PushMessage
from app.schemas.common import PushPlatform
from app.schemas.notifications import PushDeviceResponse, RegisterPushDeviceRequest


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
