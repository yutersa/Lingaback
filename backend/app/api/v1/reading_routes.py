from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import reading_service
from app.schemas.common import CefrLevel
from app.schemas.reading import (
    ReadingPassageListResponse,
    ReadingSessionResponse,
    SessionPresetListResponse,
    StartReadingSessionRequest,
    SubmitReadingAnswersRequest,
)

router = APIRouter(prefix="/api/v1")


@router.get(
    "/content/presets",
    tags=["Content"],
    status_code=status.HTTP_200_OK,
    operation_id="listSessionPresets",
    response_model=SessionPresetListResponse,
)
async def list_session_presets_route(
    conn: Db,
    principal: AuthUser,
) -> SessionPresetListResponse:
    return await reading_service.list_session_presets(conn, principal=principal)


@router.get(
    "/reading/passages",
    tags=["Reading"],
    status_code=status.HTTP_200_OK,
    operation_id="listReadingPassages",
    response_model=ReadingPassageListResponse,
)
async def list_reading_passages_route(
    conn: Db,
    _principal: AuthUser,
    interest: Annotated[str | None, Query()] = None,
    cefr_level: Annotated[CefrLevel | None, Query()] = None,
    exclude_missing_media: Annotated[bool, Query()] = True,
) -> ReadingPassageListResponse:
    return await reading_service.list_reading_passages(
        conn,
        interest=interest,
        cefr_level=cefr_level,
        exclude_missing_media=exclude_missing_media,
    )


@router.post(
    "/reading/sessions",
    tags=["Reading"],
    status_code=status.HTTP_201_CREATED,
    operation_id="startReadingSession",
    response_model=ReadingSessionResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def start_reading_session_route(
    body: StartReadingSessionRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ReadingSessionResponse:
    return await reading_service.start_reading_session(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.get(
    "/reading/sessions/{session_id}",
    tags=["Reading"],
    status_code=status.HTTP_200_OK,
    operation_id="getReadingSession",
    response_model=ReadingSessionResponse,
)
async def get_reading_session_route(
    session_id: UUID,
    conn: Db,
    principal: AuthUser,
) -> ReadingSessionResponse:
    return await reading_service.get_reading_session(
        conn,
        principal=principal,
        session_id=session_id,
    )


@router.post(
    "/reading/sessions/{session_id}/answers",
    tags=["Reading"],
    status_code=status.HTTP_200_OK,
    operation_id="submitReadingAnswers",
    response_model=ReadingSessionResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def submit_reading_answers_route(
    session_id: UUID,
    body: SubmitReadingAnswersRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ReadingSessionResponse:
    return await reading_service.submit_reading_answers(
        conn,
        settings=settings,
        principal=principal,
        session_id=session_id,
        request_body=body,
        mutation_key=mutation_key,
    )
