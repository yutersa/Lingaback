import asyncio
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4, uuid7

import asyncpg
import httpx
import pytest

from tests.integration.conftest import (
    RegisterUserFn,
    assert_error_envelope,
    idem_headers,
)


async def _credit_user(
    db_conn: asyncpg.Connection,
    user_id: UUID,
    *,
    device_id: str,
    xp: int = 0,
    gems: int = 0,
) -> None:
    await db_conn.execute(
        "INSERT INTO economy_ledger "
        "(id, user_id, idempotency_key, operation_type, gems_delta, xp_delta, source_device_id) "
        "VALUES ($1, $2, $3, 'admin_adjustment'::economy_operation_type, $4, $5, $6)",
        uuid7(),
        user_id,
        uuid7(),
        gems,
        xp,
        device_id,
    )


def _uuidv7_at(timestamp: datetime) -> UUID:
    unix_ms = int(timestamp.timestamp() * 1000) & ((1 << 48) - 1)
    base_int = uuid7().int
    low_80 = base_int & ((1 << 80) - 1)
    return UUID(int=(unix_ms << 80) | low_80)


async def test_economy_ledger_immutability_trigger_blocks_update_and_delete(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Ledger Guard User")
    await _credit_user(db_conn, user.user_id, device_id="ledger-dev-01", xp=50, gems=100)

    ledger_resp = await client.get("/api/v1/economy/ledger", headers=user.headers)
    assert ledger_resp.status_code == 200, ledger_resp.text
    entries = ledger_resp.json()["entries"]
    assert len(entries) >= 1
    entry_id = UUID(entries[0]["id"])

    with pytest.raises(asyncpg.IntegrityConstraintViolationError):
        await db_conn.execute(
            "UPDATE economy_ledger SET gems_delta = 999 WHERE id = $1",
            entry_id,
        )

    with pytest.raises(asyncpg.IntegrityConstraintViolationError):
        await db_conn.execute(
            "DELETE FROM economy_ledger WHERE id = $1",
            entry_id,
        )


async def test_idempotency_key_validation_replay_and_payload_mismatch(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Idempotency Tester")
    await _credit_user(db_conn, user.user_id, device_id="idem-seed-01", gems=400)

    v4_resp = await client.post(
        "/api/v1/economy/shop/streak-freeze",
        headers=idem_headers(user.access_token, key=str(uuid4())),
    )
    assert_error_envelope(v4_resp, 400, "INVALID_IDEMPOTENCY_KEY")

    missing_resp = await client.post(
        "/api/v1/economy/shop/streak-freeze",
        headers=user.headers,
    )
    assert_error_envelope(missing_resp, 400, "INVALID_IDEMPOTENCY_KEY")

    shop_key = str(uuid7())
    buy_1 = await client.post(
        "/api/v1/economy/shop/streak-freeze",
        headers=idem_headers(user.access_token, key=shop_key),
    )
    assert buy_1.status_code == 200, buy_1.text
    buy_1_body = buy_1.json()
    assert buy_1_body["balance"]["gems"] == 200
    assert buy_1_body["balance"]["streak_freezes"] == 1

    buy_replay = await client.post(
        "/api/v1/economy/shop/streak-freeze",
        headers=idem_headers(user.access_token, key=shop_key),
    )
    assert buy_replay.status_code == 200, buy_replay.text
    assert buy_replay.json() == buy_1_body

    sync_key = str(uuid7())
    payload_a: dict[str, object] = {
        "device_id": "idem-sync-01",
        "xp_g_counter": {"idem-sync-01": 35},
        "gems_g_counter": {"idem-sync-01": 15},
        "vocab_updates": [],
    }
    sync_1 = await client.post(
        "/api/v1/sync/crdt",
        json=payload_a,
        headers=idem_headers(user.access_token, key=sync_key),
    )
    assert sync_1.status_code == 200, sync_1.text
    sync_1_body = sync_1.json()
    assert sync_1_body["merged_xp_delta"] == 0
    assert sync_1_body["merged_gems_delta"] == 0
    assert sync_1_body["balance"]["total_xp"] == 0
    assert sync_1_body["balance"]["gems"] == 200

    sync_replay = await client.post(
        "/api/v1/sync/crdt",
        json=payload_a,
        headers=idem_headers(user.access_token, key=sync_key),
    )
    assert sync_replay.status_code == 200, sync_replay.text
    assert sync_replay.json() == sync_1_body

    payload_b: dict[str, object] = {
        "device_id": "idem-sync-01",
        "xp_g_counter": {"idem-sync-01": 99},
        "gems_g_counter": {"idem-sync-01": 15},
        "vocab_updates": [],
    }
    mismatch_resp = await client.post(
        "/api/v1/sync/crdt",
        json=payload_b,
        headers=idem_headers(user.access_token, key=sync_key),
    )
    assert_error_envelope(mismatch_resp, 409, "IDEMPOTENCY_KEY_PAYLOAD_MISMATCH")


async def test_concurrent_double_spend_allows_exactly_one_purchase(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Race Condition User")
    await _credit_user(db_conn, user.user_id, device_id="race-dev-01", gems=200)

    async def _buy_once() -> httpx.Response:
        return await client.post(
            "/api/v1/economy/shop/streak-freeze",
            headers=idem_headers(user.access_token),
        )

    resp_a, resp_b = await asyncio.gather(_buy_once(), _buy_once())
    statuses = sorted([resp_a.status_code, resp_b.status_code])
    assert statuses == [200, 409], (resp_a.text, resp_b.text)

    failed_resp = resp_a if resp_a.status_code == 409 else resp_b
    assert_error_envelope(failed_resp, 409, "INSUFFICIENT_GEMS")

    balance_resp = await client.get("/api/v1/economy/balance", headers=user.headers)
    assert balance_resp.status_code == 200, balance_resp.text
    balance = balance_resp.json()
    assert balance["gems"] == 0
    assert balance["streak_freezes"] == 1


async def test_heart_regen_blocks_clock_tampering_and_clamps_bounds(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Heart Regen User")
    now_utc = datetime.now(UTC)

    await db_conn.execute(
        "UPDATE users SET hearts = 2, last_heart_regen_at = $2 WHERE id = $1",
        user.user_id,
        now_utc - timedelta(hours=5),
    )

    tampered_resp = await client.post(
        "/api/v1/economy/hearts/regen",
        json={"client_timestamp": (now_utc + timedelta(hours=12)).isoformat()},
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(tampered_resp, 400, "CLOCK_TAMPERING_DETECTED")

    partial_resp = await client.post(
        "/api/v1/economy/hearts/regen",
        json={"client_timestamp": datetime.now(UTC).isoformat()},
        headers=idem_headers(user.access_token),
    )
    assert partial_resp.status_code == 200, partial_resp.text
    partial = partial_resp.json()
    assert partial["hearts"] == 3
    assert partial["hearts_restored"] == 1
    assert partial["next_heart_in_seconds"] is not None
    assert partial["next_heart_in_seconds"] > 0

    await db_conn.execute(
        "UPDATE users SET hearts = 2, last_heart_regen_at = $2 WHERE id = $1",
        user.user_id,
        now_utc - timedelta(hours=24),
    )

    clamped_resp = await client.post(
        "/api/v1/economy/hearts/regen",
        json={"client_timestamp": datetime.now(UTC).isoformat()},
        headers=idem_headers(user.access_token),
    )
    assert clamped_resp.status_code == 200, clamped_resp.text
    clamped = clamped_resp.json()
    assert clamped["hearts"] == 5
    assert clamped["hearts_restored"] == 3
    assert clamped["last_heart_regen_at"] is None
    assert clamped["next_heart_in_seconds"] is None


async def test_crdt_sync_applies_ledger_merges_vocab_and_preserves_hearts(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="CRDT Sync User")

    create_vocab = await client.post(
        "/api/v1/vocab",
        json={"word": "ephemeral", "translation": "мимолётный"},
        headers=idem_headers(user.access_token),
    )
    assert create_vocab.status_code == 201, create_vocab.text

    await db_conn.execute(
        "UPDATE users SET hearts = 3, last_heart_regen_at = NOW() WHERE id = $1",
        user.user_id,
    )

    newer_ts = datetime.now(UTC)
    next_due = newer_ts + timedelta(days=7)
    sync_resp = await client.post(
        "/api/v1/sync/crdt",
        json={
            "device_id": "offline-tablet-01",
            "xp_g_counter": {"offline-tablet-01": 120},
            "gems_g_counter": {"offline-tablet-01": 75},
            "vocab_updates": [
                {
                    "word": "ephemeral",
                    "translation": "мимолётный",
                    "stability": 4.5,
                    "difficulty_fsrs": 4.2,
                    "easiness_factor": 2.6,
                    "interval_days": 7,
                    "repetition": 3,
                    "lapse_count": 0,
                    "consecutive_failures": 0,
                    "is_leech": False,
                    "last_reviewed_at": newer_ts.isoformat(),
                    "next_review_at": next_due.isoformat(),
                    "updated_at": newer_ts.isoformat(),
                },
                {
                    "word": "resilient",
                    "translation": "устойчивый",
                    "stability": 2.1,
                    "difficulty_fsrs": 5.0,
                    "easiness_factor": 2.5,
                    "interval_days": 3,
                    "repetition": 1,
                    "lapse_count": 0,
                    "consecutive_failures": 0,
                    "is_leech": False,
                    "last_reviewed_at": newer_ts.isoformat(),
                    "next_review_at": (newer_ts + timedelta(days=3)).isoformat(),
                    "updated_at": newer_ts.isoformat(),
                },
            ],
        },
        headers=idem_headers(user.access_token),
    )
    assert sync_resp.status_code == 200, sync_resp.text
    synced = sync_resp.json()
    assert synced["merged_xp_delta"] == 0
    assert synced["merged_gems_delta"] == 0
    assert synced["merged_vocab_count"] == 2
    assert synced["balance"]["total_xp"] == 0
    assert synced["balance"]["gems"] == 0
    assert synced["balance"]["hearts"] == 3

    ledger_resp = await client.get("/api/v1/economy/ledger", headers=user.headers)
    assert ledger_resp.status_code == 200, ledger_resp.text
    crdt_entries = [
        entry
        for entry in ledger_resp.json()["entries"]
        if entry["operation_type"] == "crdt_offline_sync"
    ]
    assert crdt_entries == []

    league_resp = await client.get("/api/v1/economy/league", headers=user.headers)
    assert_error_envelope(league_resp, 404, "LEAGUE_NOT_FOUND")

    stale_ts = newer_ts - timedelta(hours=2)
    stale_sync = await client.post(
        "/api/v1/sync/crdt",
        json={
            "device_id": "stale-phone-02",
            "xp_g_counter": {},
            "gems_g_counter": {},
            "vocab_updates": [
                {
                    "word": "ephemeral",
                    "translation": "мимолётный",
                    "stability": 0.5,
                    "difficulty_fsrs": 7.0,
                    "easiness_factor": 2.0,
                    "interval_days": 1,
                    "repetition": 1,
                    "lapse_count": 1,
                    "consecutive_failures": 1,
                    "is_leech": False,
                    "last_reviewed_at": stale_ts.isoformat(),
                    "next_review_at": (stale_ts + timedelta(days=1)).isoformat(),
                    "updated_at": stale_ts.isoformat(),
                },
            ],
        },
        headers=idem_headers(user.access_token),
    )
    assert stale_sync.status_code == 200, stale_sync.text
    assert stale_sync.json()["balance"]["hearts"] == 3

    vocab_list = await client.get("/api/v1/vocab", headers=user.headers)
    assert vocab_list.status_code == 200, vocab_list.text
    by_word = {item["word"]: item for item in vocab_list.json()["items"]}
    assert set(by_word.keys()) == {"ephemeral", "resilient"}
    assert by_word["ephemeral"]["repetition"] == 3
    assert by_word["ephemeral"]["stability"] == pytest.approx(4.5)
    assert by_word["ephemeral"]["lapse_count"] >= 1


async def test_crdt_sync_rejects_future_timestamps_and_malformed_counters(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
) -> None:
    user = await register_user(display_name="CRDT Validation User")
    future_ts = datetime.now(UTC) + timedelta(minutes=10)

    future_resp = await client.post(
        "/api/v1/sync/crdt",
        json={
            "device_id": "skew-device-01",
            "vocab_updates": [
                {
                    "word": "poison",
                    "translation": "яд",
                    "stability": 2.0,
                    "difficulty_fsrs": 5.0,
                    "easiness_factor": 2.5,
                    "interval_days": 5,
                    "repetition": 1,
                    "lapse_count": 0,
                    "consecutive_failures": 0,
                    "is_leech": False,
                    "last_reviewed_at": future_ts.isoformat(),
                    "next_review_at": (future_ts + timedelta(days=5)).isoformat(),
                    "updated_at": future_ts.isoformat(),
                },
            ],
        },
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(future_resp, 400, "CLOCK_TAMPERING_DETECTED")

    overflow_resp = await client.post(
        "/api/v1/sync/crdt",
        json={
            "device_id": "overflow-device-01",
            "xp_g_counter": {"dev-1": 2_147_483_648},
            "gems_g_counter": {},
            "vocab_updates": [],
        },
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(overflow_resp, 422, "VALIDATION_ERROR")

    blank_key_resp = await client.post(
        "/api/v1/sync/crdt",
        json={
            "device_id": "blank-device-01",
            "xp_g_counter": {"   ": 10},
            "gems_g_counter": {},
            "vocab_updates": [],
        },
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(blank_key_resp, 422, "VALIDATION_ERROR")


async def test_idempotency_stale_uuidv7_and_expired_receipt_replay_cannot_refill_free_hearts(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Refill Replay User")
    await _credit_user(db_conn, user.user_id, device_id="refill-seed-01", gems=300)
    await db_conn.execute(
        "UPDATE users SET hearts = 1, last_heart_regen_at = NOW() WHERE id = $1",
        user.user_id,
    )

    stale_key = str(_uuidv7_at(datetime.now(UTC) - timedelta(hours=48)))
    stale_resp = await client.post(
        "/api/v1/economy/shop/hearts",
        headers=idem_headers(user.access_token, key=stale_key),
    )
    assert_error_envelope(stale_resp, 400, "INVALID_IDEMPOTENCY_KEY")

    fresh_key = str(uuid7())
    first_buy = await client.post(
        "/api/v1/economy/shop/hearts",
        headers=idem_headers(user.access_token, key=fresh_key),
    )
    assert first_buy.status_code == 200, first_buy.text
    assert first_buy.json()["balance"]["hearts"] == 5
    assert first_buy.json()["balance"]["gems"] == 200

    await db_conn.execute(
        "UPDATE users SET hearts = 1, last_heart_regen_at = NOW() WHERE id = $1",
        user.user_id,
    )
    await db_conn.execute(
        "DELETE FROM backend_internal.mutation_receipts WHERE key = $1",
        UUID(fresh_key),
    )

    replay_after_purge = await client.post(
        "/api/v1/economy/shop/hearts",
        headers=idem_headers(user.access_token, key=fresh_key),
    )
    assert_error_envelope(replay_after_purge, 409, "IDEMPOTENCY_KEY_PAYLOAD_MISMATCH")

    hearts_after = await db_conn.fetchval("SELECT hearts FROM users WHERE id = $1", user.user_id)
    gems_after = await db_conn.fetchval("SELECT gems FROM users WHERE id = $1", user.user_id)
    assert hearts_after == 1
    assert gems_after == 200
