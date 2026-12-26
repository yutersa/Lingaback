from typing import Annotated

from fastapi import APIRouter, Depends, Header, Path, Response, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    FcmClientDep,
    MutationKey,
    require_internal_cron_secret,
)
from app.application import notification_service
from app.schemas.notifications import (
    PushDeviceResponse,
    PushDispatchResponse,
    RegisterPushDeviceRequest,
)

router = APIRouter(prefix="/api/v1/notifications", tags=["Notifications"])


@router.put(
    "/devices",
    status_code=status.HTTP_200_OK,
    operation_id="registerPushDevice",
    response_model=PushDeviceResponse,
)
async def register_push_device_route(
    body: RegisterPushDeviceRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> PushDeviceResponse:
    return await notification_service.register_push_device(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.delete(
    "/devices/{device_fingerprint}",
    status_code=status.HTTP_204_NO_CONTENT,
    operation_id="unregisterPushDevice",
    response_class=Response,
)
async def unregister_push_device_route(
    device_fingerprint: Annotated[str, Path(min_length=4, max_length=128)],
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> Response:
    await notification_service.unregister_push_device(
        conn,
        settings=settings,
        principal=principal,
        device_fingerprint=device_fingerprint,
        mutation_key=mutation_key,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/dispatch",
    status_code=status.HTTP_200_OK,
    operation_id="dispatchScheduledNotifications",
    response_model=PushDispatchResponse,
    dependencies=[Depends(require_internal_cron_secret)],
)
async def dispatch_scheduled_notifications_route(
    conn: Db,
    settings: AppSettings,
    fcm_client: FcmClientDep,
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> PushDispatchResponse:
    del idempotency_key
    return await notification_service.dispatch_scheduled_notifications(
        conn,
        settings=settings,
        client=fcm_client,
    )
