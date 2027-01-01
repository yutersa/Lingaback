from fastapi import APIRouter, Depends, status

from app.api.dependencies import (
    AppSettings,
    AuthUser,
    Db,
    MutationKey,
    limit_heavy_user_requests,
)
from app.application import feedback_service
from app.schemas.feedback import ContentErrorReportRequest, ContentErrorReportResponse

router = APIRouter(prefix="/api/v1/feedback", tags=["Feedback"])


@router.post(
    "/content-report",
    status_code=status.HTTP_201_CREATED,
    operation_id="reportContentError",
    response_model=ContentErrorReportResponse,
    dependencies=[Depends(limit_heavy_user_requests)],
)
async def report_content_error_route(
    body: ContentErrorReportRequest,
    conn: Db,
    settings: AppSettings,
    principal: AuthUser,
    mutation_key: MutationKey,
) -> ContentErrorReportResponse:
    return await feedback_service.submit_content_error_report(
        conn,
        settings=settings,
        principal=principal,
        request_body=body,
        mutation_key=mutation_key,
    )
