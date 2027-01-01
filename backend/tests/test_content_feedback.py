import importlib
from datetime import UTC, datetime
from typing import Any
from uuid import UUID, uuid4

import pytest
from pydantic import SecretStr

from app.application import feedback_service
from app.application.context import Principal
from app.config import Settings
from app.infrastructure.db import idempotency
from app.infrastructure.db.repositories import feedback_repo
from app.schemas.feedback import (
    ContentErrorReportRequest,
    ContentReportKind,
    ContentReportReason,
)


def _settings() -> Settings:
    return Settings(
        app_env="test",
        jwt_secret_key=SecretStr("sample-feedback-jwt-secret-32-bytes-key"),
    )


@pytest.mark.asyncio
async def test_submit_content_error_report_persists_with_idempotency(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    created_calls: list[dict[str, object]] = []
    report_id = uuid4()
    now = datetime.now(UTC)
    principal = Principal(user_id=uuid4(), session_id=uuid4())

    async def _fake_create(
        conn: Any,
        *,
        user_id: UUID,
        content_kind: str,
        content_id: str,
        reason: str,
        comment: str,
    ) -> feedback_repo.ContentErrorReportRow:
        _ = conn
        created_calls.append(
            {
                "user_id": user_id,
                "content_kind": content_kind,
                "content_id": content_id,
                "reason": reason,
                "comment": comment,
            }
        )
        return feedback_repo.ContentErrorReportRow(
            id=report_id,
            user_id=user_id,
            content_kind=content_kind,
            content_id=content_id,
            reason=reason,
            comment=comment,
            created_at=now,
        )

    async def _fake_replay(
        conn: Any,
        *,
        scope: str,
        key: UUID,
        operation: str,
        payload: dict[str, object],
        execute: Any,
        encode: Any,
        decode: Any,
        user_id: UUID,
        ttl_seconds: int,
    ) -> Any:
        _ = conn, scope, key, operation, payload, encode, decode, user_id, ttl_seconds
        value = await execute()
        return idempotency.ReplayResult(value=value, replayed=False)

    monkeypatch.setattr(feedback_repo, "create_content_error_report", _fake_create)
    monkeypatch.setattr(feedback_service, "replay_mutation", _fake_replay)

    body = ContentErrorReportRequest(
        content_kind=ContentReportKind.EXERCISE,
        content_id="01900000-0000-7000-8100-000000000001",
        reason=ContentReportReason.TYPO,
        comment="Missing article in prompt",
    )
    fake_conn: Any = object()
    resp = await feedback_service.submit_content_error_report(
        fake_conn,
        settings=_settings(),
        principal=principal,
        request_body=body,
        mutation_key=uuid4(),
    )

    assert resp.id == report_id
    assert resp.content_kind == ContentReportKind.EXERCISE
    assert resp.reason == ContentReportReason.TYPO
    assert len(created_calls) == 1
    assert created_calls[0]["comment"] == "Missing article in prompt"


def test_migration_0011_revision_fits_alembic_varchar_32() -> None:
    mod = importlib.import_module("app.migrations.versions.0011_content_error_reports")
    assert mod.revision == "0011_content_error_reports"
    assert len(mod.revision) <= 32
    assert mod.down_revision == "0010_email_otp_codes"
