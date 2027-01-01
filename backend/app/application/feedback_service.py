from uuid import UUID

from app.application import encode_model, model_decoder
from app.application.context import Principal
from app.config import Settings
from app.infrastructure.db.idempotency import replay_mutation
from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories import feedback_repo
from app.schemas.feedback import (
    ContentErrorReportRequest,
    ContentErrorReportResponse,
    ContentReportKind,
    ContentReportReason,
)


async def submit_content_error_report(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: ContentErrorReportRequest,
    mutation_key: UUID,
) -> ContentErrorReportResponse:
    async def _execute() -> ContentErrorReportResponse:
        row = await feedback_repo.create_content_error_report(
            conn,
            user_id=principal.user_id,
            content_kind=request_body.content_kind.value,
            content_id=request_body.content_id,
            reason=request_body.reason.value,
            comment=request_body.comment,
        )
        return ContentErrorReportResponse(
            id=row.id,
            content_kind=ContentReportKind(row.content_kind),
            content_id=row.content_id,
            reason=ContentReportReason(row.reason),
            created_at=row.created_at,
        )

    replay = await replay_mutation(
        conn,
        scope=f"user:{principal.user_id}:feedback:content-report",
        key=mutation_key,
        operation="reportContentError",
        payload=request_body.model_dump(mode="json"),
        execute=_execute,
        encode=encode_model,
        decode=model_decoder(ContentErrorReportResponse),
        user_id=principal.user_id,
        ttl_seconds=settings.idempotency_receipt_ttl_seconds,
    )
    return replay.value
