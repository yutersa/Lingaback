from typing import Annotated

from fastapi import APIRouter, Depends, Query, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import sync_service
from app.schemas.sync import CrdtSyncRequest, CrdtSyncResponse, OfflineSyncPackResponse

router = APIRouter(prefix="/api/v1/sync", tags=["Sync"])


@router.get(
    "/offline-pack",
    status_code=status.HTTP_200_OK,
    operation_id="getOfflineSyncPack",
    response_model=OfflineSyncPackResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def get_offline_sync_pack_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    exercise_limit: Annotated[int, Query(ge=1, le=60)] = 40,
    reading_limit: Annotated[int, Query(ge=0, le=10)] = 5,
) -> OfflineSyncPackResponse:
    return await sync_service.get_offline_sync_pack(
        conn,
        settings=settings,
        principal=principal,
        exercise_limit=exercise_limit,
        reading_limit=reading_limit,
    )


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
