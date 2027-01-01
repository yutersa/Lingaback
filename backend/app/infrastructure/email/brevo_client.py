import html
import logging
from enum import StrEnum
from typing import Final, Protocol

import httpx

from app.config import Settings
from app.errors import CatalogException

_LOGGER: Final[logging.Logger] = logging.getLogger(__name__)
_HTTP_TIMEOUT_SECONDS: Final[float] = 10.0


class EmailOtpPurpose(StrEnum):
    VERIFY_EMAIL = "verify_email"
    ACCOUNT_RECOVERY = "reset_password"


class EmailSenderProtocol(Protocol):
    async def send_otp_email(
        self,
        *,
        to_email: str,
        to_name: str,
        code: str,
        purpose: EmailOtpPurpose,
        locale: str,
        ttl_minutes: int,
    ) -> None: ...

    async def aclose(self) -> None: ...


def _render_otp_email(
    *,
    code: str,
    purpose: EmailOtpPurpose,
    locale: str,
    ttl_minutes: int,
) -> tuple[str, str, str]:
    is_ru = locale.strip().lower().startswith("ru")
    safe_code = html.escape(code)
    if purpose == EmailOtpPurpose.VERIFY_EMAIL:
        if is_ru:
            subject = "Языковед: подтверждение почты"
            headline = "Подтверждение электронной почты"
            lead = (
                f"Введите этот одноразовый пин в приложении Языковед. "
                f"Он действует {ttl_minutes} мин."
            )
            footer = "Если вы не запрашивали подтверждение, просто проигнорируйте письмо."
        else:
            subject = "Yazykoved: email verification code"
            headline = "Verify your email"
            lead = (
                f"Enter this code in the Yazykoved app. "
                f"The code expires in {ttl_minutes} min."
            )
            footer = "If you did not request this verification, you can safely ignore this email."
    else:
        if is_ru:
            subject = "Языковед: восстановление доступа"
            headline = "Восстановление пароля"
            lead = (
                f"Введите этот одноразовый пин в приложении, чтобы задать новый пароль. "
                f"Он действует {ttl_minutes} мин."
            )
            footer = "Если вы не запрашивали восстановление, просто проигнорируйте письмо."
        else:
            subject = "Yazykoved: password reset code"
            headline = "Reset your password"
            lead = (
                f"Enter this code in the app to set a new password. "
                f"The code expires in {ttl_minutes} min."
            )
            footer = "If you did not request a password reset, you can safely ignore this email."

    text_body = f"{headline}\n\n{lead}\n\n{code}\n\n{footer}\n"
    html_body = (
        '<!doctype html><html><body style="margin:0;padding:24px;background:#000000;'
        'color:#ffffff;font-family:Inter,Arial,sans-serif;">'
        '<div style="max-width:460px;margin:0 auto;background:#121212;border-radius:24px;'
        'padding:28px;">'
        f'<h1 style="margin:0 0 12px;font-size:22px;font-weight:600;color:#ffffff;">'
        f"{html.escape(headline)}</h1>"
        f'<p style="margin:0 0 20px;font-size:15px;line-height:1.45;color:#9a9a9a;">'
        f"{html.escape(lead)}</p>"
        '<div style="background:#1a1a1d;border-radius:16px;padding:18px;text-align:center;'
        'font-size:32px;font-weight:700;letter-spacing:8px;color:#ffffff;">'
        f"{safe_code}</div>"
        f'<p style="margin:20px 0 0;font-size:13px;line-height:1.4;color:#6e6e6e;">'
        f"{html.escape(footer)}</p>"
        "</div></body></html>"
    )
    return subject, text_body, html_body


class BrevoEmailClient:
    def __init__(
        self,
        settings: Settings,
        *,
        http_client: httpx.AsyncClient | None = None,
    ) -> None:
        self._settings = settings
        self._owns_client = http_client is None
        self._http_client = http_client

    def _client(self) -> httpx.AsyncClient:
        if self._http_client is None:
            self._http_client = httpx.AsyncClient(timeout=_HTTP_TIMEOUT_SECONDS)
        return self._http_client

    async def send_otp_email(
        self,
        *,
        to_email: str,
        to_name: str,
        code: str,
        purpose: EmailOtpPurpose,
        locale: str,
        ttl_minutes: int,
    ) -> None:
        if not self._settings.is_email_otp_ready:
            raise CatalogException("AUTH_EMAIL_OTP_DISABLED")
        api_key = self._settings.brevo_api_key.get_secret_value().strip()
        from_email = (self._settings.email_from_address or "").strip()
        from_name = self._settings.email_from_name.strip() or "Языковед"
        subject, text_body, html_body = _render_otp_email(
            code=code,
            purpose=purpose,
            locale=locale,
            ttl_minutes=ttl_minutes,
        )
        payload: dict[str, object] = {
            "sender": {"name": from_name, "email": from_email},
            "to": [{"email": to_email, "name": to_name or to_email}],
            "subject": subject,
            "htmlContent": html_body,
            "textContent": text_body,
        }
        headers = {
            "api-key": api_key,
            "accept": "application/json",
            "content-type": "application/json",
        }
        try:
            response = await self._client().post(
                self._settings.brevo_api_url,
                json=payload,
                headers=headers,
            )
        except httpx.HTTPError as exc:
            _LOGGER.warning("Brevo email delivery network failure: %s", type(exc).__name__)
            raise CatalogException("AUTH_EMAIL_DELIVERY_FAILED") from exc
        if response.status_code < 200 or response.status_code >= 300:
            _LOGGER.warning("Brevo email delivery failed with status=%s", response.status_code)
            raise CatalogException("AUTH_EMAIL_DELIVERY_FAILED")

    async def aclose(self) -> None:
        if self._owns_client and self._http_client is not None:
            await self._http_client.aclose()
            self._http_client = None
