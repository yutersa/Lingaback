import asyncio
from dataclasses import dataclass
from typing import Final, Protocol, cast

import httpx
import jwt

from app.config import Settings
from app.errors import CatalogException
from app.schemas.auth import OAuthLoginRequest
from app.schemas.common import AuthProvider

_GOOGLE_JWKS_URL: Final[str] = "https://www.googleapis.com/oauth2/v3/certs"
_FIREBASE_JWKS_URL: Final[str] = (
    "https://www.googleapis.com/service_accounts/v1/jwk/"
    "securetoken@system.gserviceaccount.com"
)
_GOOGLE_ISSUERS: Final[frozenset[str]] = frozenset(
    {"accounts.google.com", "https://accounts.google.com"}
)
_VK_AUTH_URL: Final[str] = "https://id.vk.com/oauth2/auth"
_VK_USER_INFO_URL: Final[str] = "https://id.vk.com/oauth2/user_info"
_HTTP_TIMEOUT_SECONDS: Final[float] = 10.0

_GOOGLE_JWK_CLIENT: Final[jwt.PyJWKClient] = jwt.PyJWKClient(_GOOGLE_JWKS_URL, cache_keys=True)
_FIREBASE_JWK_CLIENT: Final[jwt.PyJWKClient] = jwt.PyJWKClient(_FIREBASE_JWKS_URL, cache_keys=True)


@dataclass(frozen=True, slots=True)
class VerifiedOAuthIdentity:
    provider: AuthProvider
    subject: str
    email: str | None
    email_verified: bool
    display_name: str | None


class OAuthVerifierProtocol(Protocol):
    async def verify(
        self,
        *,
        provider: AuthProvider,
        request_body: OAuthLoginRequest,
        settings: Settings,
    ) -> VerifiedOAuthIdentity: ...


def _str_claim(claims: dict[str, object], key: str) -> str | None:
    raw = claims.get(key)
    if isinstance(raw, str):
        cleaned = raw.strip()
        return cleaned if cleaned else None
    return None


def _bool_claim(claims: dict[str, object], key: str) -> bool:
    raw = claims.get(key)
    if isinstance(raw, bool):
        return raw
    if isinstance(raw, str):
        return raw.strip().lower() == "true"
    return False


def _decode_google_or_firebase_token(
    id_token: str,
    *,
    google_audiences: tuple[str, ...],
    firebase_project_id: str | None,
) -> dict[str, object]:
    try:
        unverified_raw = jwt.decode(
            id_token,
            options={"verify_signature": False, "verify_exp": False, "verify_aud": False},
        )
    except jwt.PyJWTError as exc:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID") from exc
    unverified = cast(dict[str, object], unverified_raw)
    issuer = _str_claim(unverified, "iss")
    firebase_issuer = (
        f"https://securetoken.google.com/{firebase_project_id}"
        if firebase_project_id
        else None
    )

    is_firebase = False
    if issuer in _GOOGLE_ISSUERS and google_audiences:
        jwk_client = _GOOGLE_JWK_CLIENT
        audiences = list(google_audiences)
        expected_issuers = list(_GOOGLE_ISSUERS)
    elif firebase_issuer is not None and issuer == firebase_issuer and firebase_project_id:
        jwk_client = _FIREBASE_JWK_CLIENT
        audiences = [firebase_project_id]
        expected_issuers = [firebase_issuer]
        is_firebase = True
    else:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")

    try:
        signing_key = jwk_client.get_signing_key_from_jwt(id_token)
        decoded_raw = jwt.decode(
            id_token,
            signing_key.key,
            algorithms=["RS256"],
            audience=audiences,
            issuer=expected_issuers,
            options={"require": ["sub", "exp", "iat", "iss", "aud"]},
        )
    except (jwt.PyJWTError, ValueError, OSError) as exc:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID") from exc
    decoded = cast(dict[str, object], decoded_raw)
    if is_firebase:
        firebase_claim = decoded.get("firebase")
        if (
            not isinstance(firebase_claim, dict)
            or firebase_claim.get("sign_in_provider") != "google.com"
        ):
            raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
    return decoded


def _validate_vk_request(
    request_body: OAuthLoginRequest,
    settings: Settings,
) -> tuple[str, str, str, str, str]:
    client_id = settings.vk_oauth_client_id
    if not client_id:
        raise CatalogException("AUTH_PROVIDER_NOT_CONFIGURED")
    code = (request_body.authorization_code or "").strip()
    verifier = (request_body.code_verifier or "").strip()
    vk_device_id = (request_body.vk_device_id or "").strip()
    redirect_uri = (request_body.redirect_uri or "").strip()
    if not code or not verifier or not vk_device_id or not redirect_uri:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
    allowed_uris = settings.vk_oauth_allowed_redirect_uris
    if not allowed_uris or redirect_uri not in allowed_uris:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
    return client_id, code, verifier, vk_device_id, redirect_uri


def _extract_vk_identity(user_payload: dict[str, object]) -> VerifiedOAuthIdentity:
    raw_user = user_payload.get("user")
    if not isinstance(raw_user, dict):
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
    user_map = cast(dict[str, object], raw_user)
    raw_uid = user_map.get("user_id")
    subject = str(raw_uid).strip() if raw_uid is not None else ""
    if not subject:
        raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
    email = _str_claim(user_map, "email")
    first_name = _str_claim(user_map, "first_name") or ""
    last_name = _str_claim(user_map, "last_name") or ""
    full_name = f"{first_name} {last_name}".strip() or None
    return VerifiedOAuthIdentity(
        provider=AuthProvider.VK,
        subject=subject,
        email=email.lower() if email else None,
        email_verified=False,
        display_name=full_name,
    )


class DefaultOAuthVerifier:
    async def verify(
        self,
        *,
        provider: AuthProvider,
        request_body: OAuthLoginRequest,
        settings: Settings,
    ) -> VerifiedOAuthIdentity:
        if provider == AuthProvider.GOOGLE:
            return await self._verify_google(request_body=request_body, settings=settings)
        if provider == AuthProvider.VK:
            return await self._verify_vk(request_body=request_body, settings=settings)
        raise CatalogException("AUTH_PROVIDER_NOT_CONFIGURED")

    async def _verify_google(
        self,
        *,
        request_body: OAuthLoginRequest,
        settings: Settings,
    ) -> VerifiedOAuthIdentity:
        if not settings.google_oauth_client_ids and not settings.firebase_project_id:
            raise CatalogException("AUTH_PROVIDER_NOT_CONFIGURED")
        token = (request_body.id_token or "").strip()
        if not token:
            raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
        claims = await asyncio.to_thread(
            _decode_google_or_firebase_token,
            token,
            google_audiences=settings.google_oauth_client_ids,
            firebase_project_id=settings.firebase_project_id,
        )
        subject = _str_claim(claims, "sub")
        if subject is None:
            raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
        email = _str_claim(claims, "email")
        return VerifiedOAuthIdentity(
            provider=AuthProvider.GOOGLE,
            subject=subject,
            email=email.lower() if email else None,
            email_verified=_bool_claim(claims, "email_verified"),
            display_name=_str_claim(claims, "name"),
        )

    async def _verify_vk(
        self,
        *,
        request_body: OAuthLoginRequest,
        settings: Settings,
    ) -> VerifiedOAuthIdentity:
        client_id, code, verifier, vk_device_id, redirect_uri = _validate_vk_request(
            request_body, settings
        )
        token_form: dict[str, str] = {
            "grant_type": "authorization_code",
            "code": code,
            "code_verifier": verifier,
            "client_id": client_id,
            "device_id": vk_device_id,
            "redirect_uri": redirect_uri,
        }
        secret = settings.vk_oauth_client_secret.get_secret_value().strip()
        if secret:
            token_form["client_secret"] = secret
        try:
            async with httpx.AsyncClient(timeout=_HTTP_TIMEOUT_SECONDS) as client:
                token_resp = await client.post(_VK_AUTH_URL, data=token_form)
                if token_resp.status_code != 200:
                    raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
                token_json_raw: object = token_resp.json()
                if not isinstance(token_json_raw, dict):
                    raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
                token_json = cast(dict[str, object], token_json_raw)
                access_token = _str_claim(token_json, "access_token")
                if access_token is None:
                    raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
                info_resp = await client.post(
                    _VK_USER_INFO_URL,
                    data={"client_id": client_id, "access_token": access_token},
                )
                if info_resp.status_code != 200:
                    raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
                info_json_raw: object = info_resp.json()
        except httpx.HTTPError as exc:
            raise CatalogException("AUTH_OAUTH_TOKEN_INVALID") from exc
        if not isinstance(info_json_raw, dict):
            raise CatalogException("AUTH_OAUTH_TOKEN_INVALID")
        return _extract_vk_identity(cast(dict[str, object], info_json_raw))
