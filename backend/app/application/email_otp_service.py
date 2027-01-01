import hashlib
import hmac
import secrets
from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager
from datetime import UTC, datetime, timedelta
from uuid import UUID

from app.application import build_user_profile
from app.application.auth_service import hash_password_async
from app.application.context import Principal, signing_key
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.db.pool import DbConnection, DbPool
from app.infrastructure.db.repositories import auth_repo, email_otp_repo, user_repo
from app.infrastructure.email import EmailOtpPurpose, EmailSenderProtocol
from app.schemas.auth import (
    EmailOtpRequestResponse,
    EmailVerificationConfirmRequest,
    EmailVerificationConfirmResponse,
    PasswordResetConfirmRequest,
    PasswordResetRequest,
)


@asynccontextmanager
async def _pool_connection(pool: DbPool, settings: Settings) -> AsyncGenerator[DbConnection]:
    conn = await pool.acquire(timeout=settings.db_acquire_timeout_seconds)
    try:
        yield conn
    finally:
        await pool.release(conn)


def _require_email_otp_ready(settings: Settings) -> None:
    if not settings.is_email_otp_ready:
        raise CatalogException("AUTH_EMAIL_OTP_DISABLED")


def _generate_otp_code() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"


def _hash_otp_code(
    settings: Settings,
    *,
    purpose: EmailOtpPurpose,
    user_id: UUID,
    email: str,
    code: str,
) -> bytes:
    message = f"{purpose.value}:{user_id}:{email.strip().lower()}:{code}".encode()
    return hmac.new(signing_key(settings).encode("utf-8"), message, hashlib.sha256).digest()


def _ttl_minutes(ttl_seconds: int) -> int:
    return max(1, (ttl_seconds + 59) // 60)


async def request_email_verification(
    pool: DbPool,
    *,
    settings: Settings,
    principal: Principal,
    email_sender: EmailSenderProtocol,
) -> EmailOtpRequestResponse:
    _require_email_otp_ready(settings)
    now = datetime.now(UTC)
    cooldown_delta = timedelta(seconds=settings.email_otp_cooldown_seconds)
    expires_at = now + timedelta(seconds=settings.email_otp_ttl_seconds)
    code = _generate_otp_code()

    otp_id: UUID | None = None
    target_email = ""
    target_name = ""
    target_locale = "ru"

    async with _pool_connection(pool, settings) as conn, conn.transaction():
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        if user.email_verified_at is not None:
            return EmailOtpRequestResponse(
                sent=False,
                already_verified=True,
                expires_in_seconds=0,
                cooldown_seconds=0,
            )
        latest = await email_otp_repo.get_latest_otp_for_user(
            conn,
            user_id=user.id,
            purpose=EmailOtpPurpose.VERIFY_EMAIL.value,
            for_update=True,
        )
        if latest is not None and latest.created_at + cooldown_delta > now:
            raise CatalogException("AUTH_EMAIL_OTP_COOLDOWN")
        await email_otp_repo.invalidate_active_otps(
            conn,
            user_id=user.id,
            purpose=EmailOtpPurpose.VERIFY_EMAIL.value,
            consumed_at=now,
        )
        code_hash = _hash_otp_code(
            settings,
            purpose=EmailOtpPurpose.VERIFY_EMAIL,
            user_id=user.id,
            email=user.email,
            code=code,
        )
        created = await email_otp_repo.create_otp_code(
            conn,
            user_id=user.id,
            email=user.email.strip().lower(),
            purpose=EmailOtpPurpose.VERIFY_EMAIL.value,
            code_hash=code_hash,
            max_attempts=settings.email_otp_max_attempts,
            created_at=now,
            expires_at=expires_at,
        )
        otp_id = created.id
        target_email = user.email
        target_name = user.display_name
        target_locale = user.native_language

    try:
        await email_sender.send_otp_email(
            to_email=target_email,
            to_name=target_name,
            code=code,
            purpose=EmailOtpPurpose.VERIFY_EMAIL,
            locale=target_locale,
            ttl_minutes=_ttl_minutes(settings.email_otp_ttl_seconds),
        )
    except Exception:
        async with _pool_connection(pool, settings) as conn, conn.transaction():
            await email_otp_repo.delete_otp_by_id(conn, otp_id=otp_id)
        raise

    return EmailOtpRequestResponse(
        sent=True,
        already_verified=False,
        expires_in_seconds=settings.email_otp_ttl_seconds,
        cooldown_seconds=settings.email_otp_cooldown_seconds,
    )


async def confirm_email_verification(
    conn: DbConnection,
    *,
    settings: Settings,
    principal: Principal,
    request_body: EmailVerificationConfirmRequest,
) -> EmailVerificationConfirmResponse:
    _require_email_otp_ready(settings)
    now = datetime.now(UTC)

    async with conn.transaction():
        user = await user_repo.find_user(conn, user_id=principal.user_id, for_update=True)
        if user is None:
            raise CatalogException("USER_NOT_FOUND")
        if user.email_verified_at is not None:
            interests = await user_repo.get_user_interests(conn, user.id)
            return EmailVerificationConfirmResponse(
                verified=True,
                email_verified_at=user.email_verified_at,
                user=build_user_profile(user, interests, now_utc=now),
            )
        otp = await email_otp_repo.get_latest_otp_for_user(
            conn,
            user_id=user.id,
            purpose=EmailOtpPurpose.VERIFY_EMAIL.value,
            for_update=True,
        )
        if (
            otp is None
            or otp.consumed_at is not None
            or otp.expires_at <= now
            or otp.attempt_count >= otp.max_attempts
            or otp.email.strip().lower() != user.email.strip().lower()
        ):
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")

        expected_hash = _hash_otp_code(
            settings,
            purpose=EmailOtpPurpose.VERIFY_EMAIL,
            user_id=user.id,
            email=user.email,
            code=request_body.code,
        )
        if not hmac.compare_digest(expected_hash, otp.code_hash):
            await email_otp_repo.increment_otp_attempts(conn, otp_id=otp.id, now_utc=now)
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")

        await email_otp_repo.mark_otp_consumed(conn, otp_id=otp.id, consumed_at=now)
        updated_user = await user_repo.mark_user_email_verified(
            conn,
            user_id=user.id,
            verified_at=now,
        )
        if updated_user is None or updated_user.email_verified_at is None:
            raise CatalogException("USER_NOT_FOUND")
        interests = await user_repo.get_user_interests(conn, updated_user.id)
        return EmailVerificationConfirmResponse(
            verified=True,
            email_verified_at=updated_user.email_verified_at,
            user=build_user_profile(updated_user, interests, now_utc=now),
        )


async def request_password_reset(
    pool: DbPool,
    *,
    settings: Settings,
    request_body: PasswordResetRequest,
    email_sender: EmailSenderProtocol,
) -> EmailOtpRequestResponse:
    _require_email_otp_ready(settings)
    now = datetime.now(UTC)
    cooldown_delta = timedelta(seconds=settings.email_otp_cooldown_seconds)
    expires_at = now + timedelta(seconds=settings.email_otp_ttl_seconds)
    normalized_email = str(request_body.email).strip().lower()
    code = _generate_otp_code()

    otp_id: UUID | None = None
    target_email: str | None = None
    target_name = ""
    target_locale = "ru"

    async with _pool_connection(pool, settings) as conn, conn.transaction():
        found = await user_repo.find_user(conn, email=normalized_email)
        user = (
            await user_repo.find_user(conn, user_id=found.id, for_update=True)
            if found is not None
            else None
        )
        if user is not None:
            latest = await email_otp_repo.get_latest_otp_for_user(
                conn,
                user_id=user.id,
                purpose=EmailOtpPurpose.ACCOUNT_RECOVERY.value,
                for_update=True,
            )
            if latest is None or latest.created_at + cooldown_delta <= now:
                await email_otp_repo.invalidate_active_otps(
                    conn,
                    user_id=user.id,
                    purpose=EmailOtpPurpose.ACCOUNT_RECOVERY.value,
                    consumed_at=now,
                )
                code_hash = _hash_otp_code(
                    settings,
                    purpose=EmailOtpPurpose.ACCOUNT_RECOVERY,
                    user_id=user.id,
                    email=user.email,
                    code=code,
                )
                created = await email_otp_repo.create_otp_code(
                    conn,
                    user_id=user.id,
                    email=normalized_email,
                    purpose=EmailOtpPurpose.ACCOUNT_RECOVERY.value,
                    code_hash=code_hash,
                    max_attempts=settings.email_otp_max_attempts,
                    created_at=now,
                    expires_at=expires_at,
                )
                otp_id = created.id
                target_email = user.email
                target_name = user.display_name
                target_locale = user.native_language

    if target_email is not None:
        try:
            await email_sender.send_otp_email(
                to_email=target_email,
                to_name=target_name,
                code=code,
                purpose=EmailOtpPurpose.ACCOUNT_RECOVERY,
                locale=target_locale,
                ttl_minutes=_ttl_minutes(settings.email_otp_ttl_seconds),
            )
        except Exception:
            if otp_id is not None:
                async with _pool_connection(pool, settings) as conn, conn.transaction():
                    await email_otp_repo.delete_otp_by_id(conn, otp_id=otp_id)
            raise

    return EmailOtpRequestResponse(
        sent=True,
        already_verified=False,
        expires_in_seconds=settings.email_otp_ttl_seconds,
        cooldown_seconds=settings.email_otp_cooldown_seconds,
    )


async def confirm_password_reset(
    pool: DbPool,
    *,
    settings: Settings,
    request_body: PasswordResetConfirmRequest,
) -> None:
    _require_email_otp_ready(settings)
    now = datetime.now(UTC)
    normalized_email = str(request_body.email).strip().lower()
    new_password_hash = await hash_password_async(request_body.new_password)

    async with _pool_connection(pool, settings) as conn, conn.transaction():
        found = await user_repo.find_user(conn, email=normalized_email)
        user = (
            await user_repo.find_user(conn, user_id=found.id, for_update=True)
            if found is not None
            else None
        )
        if user is None:
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")
        otp = await email_otp_repo.get_latest_otp_for_user(
            conn,
            user_id=user.id,
            purpose=EmailOtpPurpose.ACCOUNT_RECOVERY.value,
            for_update=True,
        )
        if (
            otp is None
            or otp.consumed_at is not None
            or otp.expires_at <= now
            or otp.attempt_count >= otp.max_attempts
            or otp.email.strip().lower() != normalized_email
        ):
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")

        expected_hash = _hash_otp_code(
            settings,
            purpose=EmailOtpPurpose.ACCOUNT_RECOVERY,
            user_id=user.id,
            email=user.email,
            code=request_body.code,
        )
        if not hmac.compare_digest(expected_hash, otp.code_hash):
            await email_otp_repo.increment_otp_attempts(conn, otp_id=otp.id, now_utc=now)
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")

        await email_otp_repo.mark_otp_consumed(conn, otp_id=otp.id, consumed_at=now)
        updated_user = await user_repo.update_user_password_and_verify_email(
            conn,
            user_id=user.id,
            password_hash=new_password_hash,
            verified_at=now,
        )
        if updated_user is None:
            raise CatalogException("AUTH_EMAIL_OTP_INVALID")
        await auth_repo.revoke_all_user_sessions(conn, user.id)
