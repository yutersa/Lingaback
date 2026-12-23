import json
import logging
import time
from collections.abc import Sequence
from dataclasses import dataclass, field
from typing import Final, cast

import httpx
import jwt

from app.config import Settings

_LOGGER = logging.getLogger("yazykoved.push")
_FCM_SCOPE: Final[str] = "https://www.googleapis.com/auth/firebase.messaging"
_DEFAULT_GOOGLE_OAUTH_URI: Final[str] = "https://oauth2.googleapis.com/token"
_HTTP_TIMEOUT_SECONDS: Final[float] = 10.0


@dataclass(frozen=True, slots=True)
class PushMessage:
    title: str
    body: str
    data: dict[str, str] = field(default_factory=dict)


@dataclass(frozen=True, slots=True)
class FcmSendResult:
    sent: int
    failed: int
    invalid_tokens: tuple[str, ...]


@dataclass(frozen=True, slots=True)
class _ServiceAccountCreds:
    project_id: str
    client_email: str
    private_key: str
    token_uri: str


def _parse_service_account(settings: Settings) -> _ServiceAccountCreds | None:
    raw = settings.firebase_service_account_json.get_secret_value().strip()
    if not raw:
        return None
    try:
        parsed_raw: object = json.loads(raw)
    except ValueError:
        _LOGGER.warning("Invalid FIREBASE_SERVICE_ACCOUNT_JSON; FCM disabled")
        return None
    if not isinstance(parsed_raw, dict):
        return None
    parsed = cast(dict[str, object], parsed_raw)
    project_id = parsed.get("project_id") or settings.firebase_project_id
    client_email = parsed.get("client_email")
    private_key = parsed.get("private_key")
    token_uri = parsed.get("token_uri") or _DEFAULT_GOOGLE_OAUTH_URI
    if (
        not isinstance(project_id, str)
        or not isinstance(client_email, str)
        or not isinstance(private_key, str)
        or not isinstance(token_uri, str)
    ):
        return None
    return _ServiceAccountCreds(
        project_id=project_id,
        client_email=client_email,
        private_key=private_key,
        token_uri=token_uri,
    )


class FcmClient:
    def __init__(self, settings: Settings) -> None:
        self._creds = _parse_service_account(settings)
        self._cached_token: str | None = None
        self._token_expires_at: float = 0.0

    @property
    def is_configured(self) -> bool:
        return self._creds is not None

    async def _get_access_token(self, client: httpx.AsyncClient) -> str | None:
        if self._creds is None:
            return None
        now = time.time()
        if self._cached_token is not None and now < self._token_expires_at - 60.0:
            return self._cached_token
        assertion_claims: dict[str, object] = {
            "iss": self._creds.client_email,
            "scope": _FCM_SCOPE,
            "aud": self._creds.token_uri,
            "iat": int(now),
            "exp": int(now) + 3600,
        }
        assertion = jwt.encode(assertion_claims, self._creds.private_key, algorithm="RS256")
        resp = await client.post(
            self._creds.token_uri,
            data={
                "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                "assertion": assertion,
            },
        )
        if resp.status_code != 200:
            _LOGGER.warning(
                "Failed to obtain Google OAuth token for FCM: HTTP %s",
                resp.status_code,
            )
            return None
        payload_raw: object = resp.json()
        if not isinstance(payload_raw, dict):
            return None
        payload = cast(dict[str, object], payload_raw)
        token = payload.get("access_token")
        expires_in = payload.get("expires_in")
        if not isinstance(token, str):
            return None
        ttl = float(expires_in) if isinstance(expires_in, (int, float)) else 3600.0
        self._cached_token = token
        self._token_expires_at = now + ttl
        return token

    async def send_to_tokens(
        self,
        tokens: Sequence[str],
        message: PushMessage,
    ) -> FcmSendResult:
        if self._creds is None or not tokens:
            return FcmSendResult(sent=0, failed=0, invalid_tokens=())
        sent = 0
        failed = 0
        invalid_tokens: list[str] = []
        url = f"https://fcm.googleapis.com/v1/projects/{self._creds.project_id}/messages:send"
        try:
            async with httpx.AsyncClient(timeout=_HTTP_TIMEOUT_SECONDS) as client:
                access_token = await self._get_access_token(client)
                if access_token is None:
                    return FcmSendResult(sent=0, failed=len(tokens), invalid_tokens=())
                headers = {"Authorization": f"Bearer {access_token}"}
                for fcm_token in tokens:
                    body: dict[str, object] = {
                        "message": {
                            "token": fcm_token,
                            "notification": {
                                "title": message.title,
                                "body": message.body,
                            },
                            "data": dict(message.data),
                        }
                    }
                    resp = await client.post(url, headers=headers, json=body)
                    if resp.status_code == 200:
                        sent += 1
                    else:
                        failed += 1
                        if resp.status_code == 404 or "UNREGISTERED" in resp.text:
                            invalid_tokens.append(fcm_token)
        except httpx.HTTPError:
            _LOGGER.warning("FCM HTTP delivery error")
            failed = max(failed, len(tokens) - sent)
        return FcmSendResult(sent=sent, failed=failed, invalid_tokens=tuple(invalid_tokens))
