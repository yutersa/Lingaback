import os

import pytest
from pydantic import SecretStr

from app.application.auth_service import _resolve_oauth_email
from app.config import Settings
from app.errors import CatalogException
from app.infrastructure.oauth import DefaultOAuthVerifier, VerifiedOAuthIdentity
from app.infrastructure.push import FcmClient, PushMessage
from app.main import create_app
from app.schemas.auth import OAuthLoginRequest
from app.schemas.common import AuthProvider, PushPlatform
from app.schemas.notifications import RegisterPushDeviceRequest


def _test_settings(*, firebase_project_id: str | None = None) -> Settings:
    raw = os.environ.get("TEST_JWT_SECRET", "dev-secret-change-in-production-min32")
    return Settings(
        app_env="test",
        jwt_secret_key=SecretStr(raw),
        firebase_project_id=firebase_project_id,
    )


async def test_vk_oauth_returns_provider_not_configured_without_client_id() -> None:
    settings = _test_settings()
    verifier = DefaultOAuthVerifier()
    req = OAuthLoginRequest(
        authorization_code="vk_code_1234",
        code_verifier="a" * 48,
        redirect_uri="yazykoved://auth/vk",
        vk_device_id="dev-1234",
        device_fingerprint="device-fp-0001",
    )
    with pytest.raises(CatalogException) as exc_info:
        await verifier.verify(provider=AuthProvider.VK, request_body=req, settings=settings)
    assert exc_info.value.code == "AUTH_PROVIDER_NOT_CONFIGURED"


async def test_google_oauth_rejects_unconfigured_and_malformed_tokens() -> None:
    verifier = DefaultOAuthVerifier()
    bad_jwt = ".".join(("not", "valid", "jwtvalue123456"))
    req = OAuthLoginRequest(
        id_token=bad_jwt,
        device_fingerprint="device-fp-0002",
    )
    with pytest.raises(CatalogException) as exc_unconf:
        await verifier.verify(
            provider=AuthProvider.GOOGLE,
            request_body=req,
            settings=_test_settings(),
        )
    assert exc_unconf.value.code == "AUTH_PROVIDER_NOT_CONFIGURED"

    with pytest.raises(CatalogException) as exc_invalid:
        await verifier.verify(
            provider=AuthProvider.GOOGLE,
            request_body=req,
            settings=_test_settings(firebase_project_id="yazykoved-app-2026"),
        )
    assert exc_invalid.value.code == "AUTH_OAUTH_TOKEN_INVALID"


def test_oauth_email_resolution_for_google_and_vk() -> None:
    google_verified = VerifiedOAuthIdentity(
        provider=AuthProvider.GOOGLE,
        subject="google-sub-1",
        email="Learner@Example.com",
        email_verified=True,
        display_name="Learner",
    )
    assert _resolve_oauth_email(google_verified) == ("learner@example.com", True)

    google_unverified = VerifiedOAuthIdentity(
        provider=AuthProvider.GOOGLE,
        subject="google-sub-2",
        email="learner@example.com",
        email_verified=False,
        display_name="Learner",
    )
    with pytest.raises(CatalogException) as exc_info:
        _resolve_oauth_email(google_unverified)
    assert exc_info.value.code == "AUTH_OAUTH_EMAIL_REQUIRED"

    vk_no_email = VerifiedOAuthIdentity(
        provider=AuthProvider.VK,
        subject="123456789",
        email=None,
        email_verified=False,
        display_name="Ivan",
    )
    email, can_link = _resolve_oauth_email(vk_no_email)
    assert email.endswith("@users.yazykoved.app")
    assert can_link is False


async def test_fcm_client_noop_when_unconfigured() -> None:
    client = FcmClient(_test_settings())
    assert client.is_configured is False
    sample_fcm = "fcm-" + "0" * 24
    result = await client.send_to_tokens(
        [sample_fcm],
        PushMessage(title="Hello", body="Time to study"),
    )
    assert result.sent == 0
    assert result.failed == 0
    assert result.invalid_tokens == ()


def test_oauth_and_push_routes_and_schemas_registered() -> None:
    sample_fcm = "fcm-" + "a" * 24
    device_req = RegisterPushDeviceRequest(
        device_fingerprint=" device-01 ",
        platform=PushPlatform.ANDROID,
        fcm_token=f" {sample_fcm} ",
        locale=" ru ",
    )
    assert device_req.device_fingerprint == "device-01"
    assert device_req.fcm_token == sample_fcm

    app = create_app(_test_settings())
    schema_paths = set(app.openapi()["paths"].keys())
    assert "/api/v1/auth/oauth/{provider}" in schema_paths
    assert "/api/v1/notifications/devices" in schema_paths
    assert "/api/v1/notifications/devices/{device_fingerprint}" in schema_paths
