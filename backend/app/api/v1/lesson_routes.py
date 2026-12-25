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
from app.application import lesson_service
from app.schemas.lesson import (
    GenerateLessonRequest,
    GrammarGraphResponse,
    LessonAnswerRequest,
    LessonEvaluationResponse,
    LessonPronunciationRequest,
    LessonSessionResponse,
    LessonSkipTypeRequest,
)

router = APIRouter(prefix="/api/v1/lessons", tags=["Lessons"])


@router.get(
    "/grammar",
    status_code=status.HTTP_200_OK,
    operation_id="getGrammarGraph",
    response_model=GrammarGraphResponse,
)
async def get_grammar_graph_route(
    conn: Db,
    principal: AuthUser,
) -> GrammarGraphResponse:
    return await lesson_service.get_grammar_graph(conn, principal=principal)


@router.post(
    "/generate",
    status_code=status.HTTP_201_CREATED,
    operation_id="generateLesson",
    response_model=LessonSessionResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def generate_lesson_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
    body: Annotated[GenerateLessonRequest | None, Body()] = None,
) -> LessonSessionResponse:
    return await lesson_service.generate_lesson(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.get(
    "/{lesson_id}",
    status_code=status.HTTP_200_OK,
    operation_id="getLessonSession",
    response_model=LessonSessionResponse,
)
async def get_lesson_session_route(
    lesson_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
) -> LessonSessionResponse:
    return await lesson_service.get_lesson_session(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
    )


@router.post(
    "/{lesson_id}/answer",
    status_code=status.HTTP_200_OK,
    operation_id="submitLessonAnswer",
    response_model=LessonEvaluationResponse,
)
async def submit_lesson_answer_route(
    lesson_id: UUID,
    body: LessonAnswerRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> LessonEvaluationResponse:
    return await lesson_service.submit_lesson_answer(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.post(
    "/{lesson_id}/pronunciation",
    status_code=status.HTTP_200_OK,
    operation_id="submitLessonPronunciation",
    response_model=LessonEvaluationResponse,
)
async def submit_lesson_pronunciation_route(
    lesson_id: UUID,
    body: LessonPronunciationRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> LessonEvaluationResponse:
    return await lesson_service.submit_lesson_pronunciation(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.post(
    "/{lesson_id}/next",
    status_code=status.HTTP_200_OK,
    operation_id="advanceLessonStep",
    response_model=LessonSessionResponse,
)
async def advance_lesson_step_route(
    lesson_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> LessonSessionResponse:
    return await lesson_service.advance_lesson_step(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        mutation_key=mutation_key,
    )


@router.post(
    "/{lesson_id}/refill",
    status_code=status.HTTP_200_OK,
    operation_id="refillLessonHearts",
    response_model=LessonSessionResponse,
)
async def refill_lesson_hearts_route(
    lesson_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> LessonSessionResponse:
    return await lesson_service.refill_lesson_hearts(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        mutation_key=mutation_key,
    )


@router.post(
    "/{lesson_id}/skip-type",
    status_code=status.HTTP_200_OK,
    operation_id="skipLessonExerciseType",
    response_model=LessonSessionResponse,
)
async def skip_lesson_exercise_type_route(
    lesson_id: UUID,
    body: LessonSkipTypeRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> LessonSessionResponse:
    return await lesson_service.skip_lesson_exercise_type(
        conn,
        settings=settings,
        principal=principal,
        lesson_id=lesson_id,
        request_body=body,
        mutation_key=mutation_key,
    )
