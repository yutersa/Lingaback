from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Body, Depends, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import placement_service
from app.schemas.placement import (
    PlacementAnswerRequest,
    PlacementSessionResponse,
    PlacementSkipTypeRequest,
    StartPlacementRequest,
)

router = APIRouter(prefix="/api/v1/placement", tags=["Placement"])


@router.post(
    "/start",
    status_code=status.HTTP_201_CREATED,
    operation_id="startPlacementTest",
    response_model=PlacementSessionResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def start_placement_test_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
    body: Annotated[StartPlacementRequest | None, Body()] = None,
) -> PlacementSessionResponse:
    return await placement_service.start_placement_test(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.get(
    "/{session_id}",
    status_code=status.HTTP_200_OK,
    operation_id="getPlacementState",
    response_model=PlacementSessionResponse,
)
async def get_placement_state_route(
    session_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
) -> PlacementSessionResponse:
    return await placement_service.get_placement_state(
        conn,
        settings=settings,
        principal=principal,
        session_id=session_id,
    )


@router.post(
    "/{session_id}/answer",
    status_code=status.HTTP_200_OK,
    operation_id="submitPlacementAnswer",
    response_model=PlacementSessionResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def submit_placement_answer_route(
    session_id: UUID,
    body: PlacementAnswerRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> PlacementSessionResponse:
    return await placement_service.submit_placement_answer(
        conn,
        settings=settings,
        principal=principal,
        session_id=session_id,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.post(
    "/{session_id}/skip-type",
    status_code=status.HTTP_200_OK,
    operation_id="skipPlacementExerciseType",
    response_model=PlacementSessionResponse,
)
async def skip_placement_exercise_type_route(
    session_id: UUID,
    body: PlacementSkipTypeRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> PlacementSessionResponse:
    return await placement_service.skip_placement_exercise_type(
        conn,
        settings=settings,
        principal=principal,
        session_id=session_id,
        request_body=body,
        mutation_key=mutation_key,
    )
