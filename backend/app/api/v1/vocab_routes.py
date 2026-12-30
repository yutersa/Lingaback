from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import vocab_service
from app.schemas.vocab import (
    CreateVocabItemRequest,
    UpdateVocabItemRequest,
    VocabItemResponse,
    VocabListResponse,
    VocabLookupResponse,
    VocabReviewRequest,
    VocabReviewResponse,
)

router = APIRouter(prefix="/api/v1/vocab", tags=["Vocab"])


@router.get(
    "",
    status_code=status.HTTP_200_OK,
    operation_id="listVocabItems",
    response_model=VocabListResponse,
)
async def list_vocab_items_route(
    conn: Db,
    principal: AuthUser,
    due_only: Annotated[bool, Query()] = False,
    limit: Annotated[int, Query(ge=1, le=200)] = 50,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> VocabListResponse:
    return await vocab_service.list_vocab_items(
        conn,
        principal=principal,
        due_only=due_only,
        limit=limit,
        offset=offset,
    )


@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    operation_id="createVocabItem",
    response_model=VocabItemResponse,
)
async def create_vocab_item_route(
    body: CreateVocabItemRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> VocabItemResponse:
    return await vocab_service.create_vocab_item(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.get(
    "/lookup",
    status_code=status.HTTP_200_OK,
    operation_id="lookupVocabTranslations",
    response_model=VocabLookupResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def lookup_vocab_translations_route(
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    q: Annotated[str, Query(min_length=1, max_length=120)],
    context: Annotated[str | None, Query(max_length=500)] = None,
) -> VocabLookupResponse:
    del principal
    return await vocab_service.lookup_vocab_translations(
        conn,
        settings=settings,
        query=q,
        context=context,
    )


@router.patch(
    "/{vocab_id}",
    status_code=status.HTTP_200_OK,
    operation_id="updateVocabItem",
    response_model=VocabItemResponse,
)
async def update_vocab_item_route(
    vocab_id: UUID,
    body: UpdateVocabItemRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> VocabItemResponse:
    return await vocab_service.update_vocab_item(
        conn,
        settings=settings,
        principal=principal,
        vocab_id=vocab_id,
        request_body=body,
        mutation_key=mutation_key,
    )


@router.delete(
    "/{vocab_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    operation_id="deleteVocabItem",
    response_class=Response,
)
async def delete_vocab_item_route(
    vocab_id: UUID,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> Response:
    await vocab_service.delete_vocab_item(
        conn,
        settings=settings,
        principal=principal,
        vocab_id=vocab_id,
        mutation_key=mutation_key,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/{vocab_id}/review",
    status_code=status.HTTP_200_OK,
    operation_id="reviewVocabItem",
    response_model=VocabReviewResponse,
)
async def review_vocab_item_route(
    vocab_id: UUID,
    body: VocabReviewRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> VocabReviewResponse:
    return await vocab_service.review_vocab_item(
        conn,
        settings=settings,
        principal=principal,
        vocab_id=vocab_id,
        request_body=body,
        mutation_key=mutation_key,
    )
