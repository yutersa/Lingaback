from uuid import uuid7

import asyncpg
import httpx

from tests.integration.conftest import (
    RegisterUserFn,
    assert_error_envelope,
    auth_headers,
    idem_headers,
)


async def test_healthz_and_readyz_probes(client: httpx.AsyncClient) -> None:
    health_resp = await client.get("/healthz")
    assert health_resp.status_code == 200, health_resp.text
    health_data = health_resp.json()
    assert health_data["status"] == "ok"
    assert isinstance(health_data["service"], str) and bool(health_data["service"])
    assert isinstance(health_data["timestamp"], str)

    ready_resp = await client.get("/readyz")
    assert ready_resp.status_code == 200, ready_resp.text
    ready_data = ready_resp.json()
    assert ready_data["status"] == "ready"
    assert ready_data["database"] == "ok"
    assert isinstance(ready_data["timestamp"], str)


async def test_auth_lifecycle_refresh_rotation_reuse_and_logout(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
) -> None:
    user = await register_user(display_name="Auth Flow User")

    me_resp = await client.get("/api/v1/auth/me", headers=user.headers)
    assert me_resp.status_code == 200, me_resp.text
    me_data = me_resp.json()
    assert me_data["id"] == str(user.user_id)
    assert me_data["email"] == user.email

    login_resp = await client.post(
        "/api/v1/auth/login",
        json={
            "email": user.email,
            "password": user.credential,
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert login_resp.status_code == 200, login_resp.text
    login_data = login_resp.json()
    expected_scheme = "bearer"
    assert login_data["token_type"] == expected_scheme
    refresh_1 = str(login_data["refresh_token"])

    rotate_resp = await client.post(
        "/api/v1/auth/refresh",
        json={
            "refresh_token": refresh_1,
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert rotate_resp.status_code == 200, rotate_resp.text
    rotated = rotate_resp.json()
    access_2 = str(rotated["access_token"])
    refresh_2 = str(rotated["refresh_token"])
    assert refresh_2 != refresh_1

    reuse_resp = await client.post(
        "/api/v1/auth/refresh",
        json={
            "refresh_token": refresh_1,
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert_error_envelope(reuse_resp, 401, "AUTH_REFRESH_REUSE_DETECTED")

    revoked_sibling_resp = await client.post(
        "/api/v1/auth/refresh",
        json={
            "refresh_token": refresh_2,
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert revoked_sibling_resp.status_code == 401
    assert revoked_sibling_resp.json()["error_code"] in {
        "AUTH_REFRESH_INVALID",
        "AUTH_REFRESH_REUSE_DETECTED",
    }

    revoked_access_resp = await client.get("/api/v1/auth/me", headers=auth_headers(access_2))
    assert_error_envelope(revoked_access_resp, 401, "AUTH_TOKEN_INVALID")

    relogin_resp = await client.post(
        "/api/v1/auth/login",
        json={
            "email": user.email,
            "password": user.credential,
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert relogin_resp.status_code == 200, relogin_resp.text
    relogin = relogin_resp.json()
    logout_resp = await client.post(
        "/api/v1/auth/logout",
        json={"refresh_token": relogin["refresh_token"]},
        headers=auth_headers(str(relogin["access_token"])),
    )
    assert logout_resp.status_code == 204

    post_logout_me = await client.get(
        "/api/v1/auth/me",
        headers=auth_headers(str(relogin["access_token"])),
    )
    assert_error_envelope(post_logout_me, 401, "AUTH_TOKEN_INVALID")

    post_logout_refresh = await client.post(
        "/api/v1/auth/refresh",
        json={
            "refresh_token": relogin["refresh_token"],
            "device_fingerprint": user.device_fingerprint,
        },
    )
    assert_error_envelope(post_logout_refresh, 401, "AUTH_REFRESH_INVALID")


async def test_missing_and_invalid_tokens_return_russian_error_envelope(
    client: httpx.AsyncClient,
) -> None:
    missing_resp = await client.get("/api/v1/auth/me")
    assert_error_envelope(missing_resp, 401, "AUTH_TOKEN_MISSING")

    invalid_resp = await client.get(
        "/api/v1/auth/me",
        headers={"Authorization": "Bearer not.a.valid.jwt"},
    )
    assert_error_envelope(invalid_resp, 401, "AUTH_TOKEN_INVALID")


async def test_cross_user_isolation_returns_404(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
) -> None:
    user_a = await register_user(display_name="Owner User A")
    user_b = await register_user(display_name="Intruder User B")

    vocab_resp = await client.post(
        "/api/v1/vocab",
        json={"word": "solitude", "translation": "уединение"},
        headers=idem_headers(user_a.access_token),
    )
    assert vocab_resp.status_code == 201, vocab_resp.text
    vocab_id = vocab_resp.json()["id"]

    placement_resp = await client.post(
        "/api/v1/placement/start",
        json={"total_questions": 15},
        headers=idem_headers(user_a.access_token),
    )
    assert placement_resp.status_code == 201, placement_resp.text
    placement_data = placement_resp.json()
    placement_id = placement_data["id"]
    first_exercise_id = placement_data["next_exercise"]["id"]

    lesson_resp = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 100},
        headers=idem_headers(user_a.access_token),
    )
    assert lesson_resp.status_code == 201, lesson_resp.text
    lesson_id = lesson_resp.json()["id"]

    b_vocab_review = await client.post(
        f"/api/v1/vocab/{vocab_id}/review",
        json={"rating": 3, "algorithm": "fsrs6"},
        headers=idem_headers(user_b.access_token),
    )
    assert_error_envelope(b_vocab_review, 404, "VOCAB_NOT_FOUND")

    b_placement_get = await client.get(
        f"/api/v1/placement/{placement_id}",
        headers=user_b.headers,
    )
    assert_error_envelope(b_placement_get, 404, "PLACEMENT_NOT_FOUND")

    b_placement_answer = await client.post(
        f"/api/v1/placement/{placement_id}/answer",
        json={
            "exercise_id": first_exercise_id,
            "user_answer": "test",
            "response_time_seconds": 2.0,
        },
        headers=idem_headers(user_b.access_token),
    )
    assert_error_envelope(b_placement_answer, 404, "PLACEMENT_NOT_FOUND")

    b_lesson_get = await client.get(f"/api/v1/lessons/{lesson_id}", headers=user_b.headers)
    assert_error_envelope(b_lesson_get, 404, "LESSON_NOT_FOUND")

    b_lesson_answer = await client.post(
        f"/api/v1/lessons/{lesson_id}/answer",
        json={"user_answer": "test", "response_time_seconds": 1.5},
        headers=idem_headers(user_b.access_token),
    )
    assert_error_envelope(b_lesson_answer, 404, "LESSON_NOT_FOUND")

    b_lesson_next = await client.post(
        f"/api/v1/lessons/{lesson_id}/next",
        headers=idem_headers(user_b.access_token),
    )
    assert_error_envelope(b_lesson_next, 404, "LESSON_NOT_FOUND")

    b_lesson_refill = await client.post(
        f"/api/v1/lessons/{lesson_id}/refill",
        headers=idem_headers(user_b.access_token),
    )
    assert_error_envelope(b_lesson_refill, 404, "LESSON_NOT_FOUND")


async def test_delete_me_cascades_economy_ledger_and_replays_idempotently(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Erasure Target")

    await db_conn.execute(
        "INSERT INTO economy_ledger "
        "(id, user_id, idempotency_key, operation_type, gems_delta, xp_delta, source_device_id) "
        "VALUES ($1, $2, $3, 'admin_adjustment'::economy_operation_type, $4, $5, $6)",
        uuid7(),
        user.user_id,
        uuid7(),
        60,
        40,
        "erasure-device-01",
    )

    ledger_before = await db_conn.fetchval(
        "SELECT COUNT(*) FROM economy_ledger WHERE user_id = $1",
        user.user_id,
    )
    assert ledger_before == 1

    delete_key = str(uuid7())
    delete_headers = idem_headers(user.access_token, key=delete_key)
    first_delete = await client.delete("/api/v1/auth/me", headers=delete_headers)
    assert first_delete.status_code == 204, first_delete.text

    user_after = await db_conn.fetchval(
        "SELECT COUNT(*) FROM users WHERE id = $1",
        user.user_id,
    )
    ledger_after = await db_conn.fetchval(
        "SELECT COUNT(*) FROM economy_ledger WHERE user_id = $1",
        user.user_id,
    )
    assert user_after == 0
    assert ledger_after == 0

    replay_delete = await client.delete("/api/v1/auth/me", headers=delete_headers)
    assert replay_delete.status_code == 204, replay_delete.text
