from dataclasses import dataclass
from datetime import datetime
from typing import Final
from uuid import UUID

import asyncpg

from app.infrastructure.db.pool import DbConnection
from app.infrastructure.db.repositories.row_codec import req_datetime, req_str, req_uuid

_SQL_INSERT_REPORT: Final[str] = (
    "INSERT INTO content_error_reports "
    "(user_id, content_kind, content_id, reason, comment) "
    "VALUES ($1, $2, $3, $4, $5) "
    "RETURNING id, user_id, content_kind, content_id, reason, comment, created_at"
)


@dataclass(frozen=True, slots=True)
class ContentErrorReportRow:
    id: UUID
    user_id: UUID
    content_kind: str
    content_id: str
    reason: str
    comment: str
    created_at: datetime


def _map_report(record: asyncpg.Record) -> ContentErrorReportRow:
    return ContentErrorReportRow(
        id=req_uuid(record, "id"),
        user_id=req_uuid(record, "user_id"),
        content_kind=req_str(record, "content_kind"),
        content_id=req_str(record, "content_id"),
        reason=req_str(record, "reason"),
        comment=req_str(record, "comment"),
        created_at=req_datetime(record, "created_at"),
    )


async def create_content_error_report(
    conn: DbConnection,
    *,
    user_id: UUID,
    content_kind: str,
    content_id: str,
    reason: str,
    comment: str,
) -> ContentErrorReportRow:
    row = await conn.fetchrow(
        _SQL_INSERT_REPORT,
        user_id,
        content_kind,
        content_id,
        reason,
        comment,
    )
    if row is None:
        raise RuntimeError("Failed to persist content error report")
    return _map_report(row)
