from fastapi import APIRouter, Depends, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import sync_service
from app.schemas.sync import CrdtSyncRequest, CrdtSyncResponse

router = APIRouter(prefix="/api/v1/sync", tags=["Sync"])


@router.post(
    "/crdt",
    status_code=status.HTTP_200_OK,
    operation_id="syncOfflineCrdt",
    response_model=CrdtSyncResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def sync_offline_crdt_route(
    body: CrdtSyncRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> CrdtSyncResponse:
    return await sync_service.sync_offline_crdt(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )
