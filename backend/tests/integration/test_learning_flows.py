from uuid import UUID

import asyncpg
import httpx
import pytest

from app.domain.string_metrics import DamerauLevenshteinMatcher
from tests.integration.conftest import (
    RegisterUserFn,
    assert_error_envelope,
    idem_headers,
)


def _craft_minor_typo(answer: str, suffix: str | None) -> str | None:
    matcher = DamerauLevenshteinMatcher()
    if len(answer) < 5:
        return None
    for idx in range(len(answer)):
        ch = answer[idx]
        if not ch.isalpha():
            continue
        replacement = "q" if ch.lower() != "q" else "z"
        candidate = answer[:idx] + replacement + answer[idx + 1 :]
        result = matcher.match(
            user_answer=candidate,
            correct_answer=answer,
            required_morpheme_suffix=suffix,
        )
        if result.is_correct and result.has_minor_typos:
            return candidate
    return None


async def _fetch_exercise_answers(
    db_conn: asyncpg.Connection,
    exercise_ids: list[str],
) -> dict[str, tuple[str, str | None]]:
    rows = await db_conn.fetch(
        "SELECT id, correct_answer, required_morpheme_suffix "
        "FROM exercises WHERE id = ANY($1::uuid[])",
        [UUID(eid) for eid in exercise_ids],
    )
    return {
        str(row["id"]): (str(row["correct_answer"]), row["required_morpheme_suffix"])
        for row in rows
    }


def _assert_flow_channel_invariants(exercises: list[dict[str, object]]) -> None:
    assert len(exercises) == 7
    exercise_types = [str(item["exercise_type"]) for item in exercises]
    assert len(set(exercise_types)) >= 3
    for idx in range(2, len(exercise_types)):
        triple = exercise_types[idx - 2 : idx + 1]
        assert len(set(triple)) > 1


async def test_vocab_create_due_filter_fsrs6_sm2_and_five_failures_leech(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
) -> None:
    user = await register_user(display_name="Vocab SRS User")

    w1_resp = await client.post(
        "/api/v1/vocab",
        json={"word": "serendipity", "translation": "счастливая случайность"},
        headers=idem_headers(user.access_token),
    )
    assert w1_resp.status_code == 201, w1_resp.text
    w1_id = w1_resp.json()["id"]

    w2_resp = await client.post(
        "/api/v1/vocab",
        json={"word": "ubiquitous", "translation": "вездесущий"},
        headers=idem_headers(user.access_token),
    )
    assert w2_resp.status_code == 201, w2_resp.text
    w2_id = w2_resp.json()["id"]

    all_list = await client.get("/api/v1/vocab", headers=user.headers)
    assert all_list.status_code == 200, all_list.text
    assert all_list.json()["total"] == 2

    due_before = await client.get("/api/v1/vocab?due_only=true", headers=user.headers)
    assert due_before.status_code == 200, due_before.text
    assert due_before.json()["total"] == 2

    fsrs_resp = await client.post(
        f"/api/v1/vocab/{w1_id}/review",
        json={"rating": 3, "algorithm": "fsrs6", "desired_retention": 0.9},
        headers=idem_headers(user.access_token),
    )
    assert fsrs_resp.status_code == 200, fsrs_resp.text
    fsrs_data = fsrs_resp.json()
    assert fsrs_data["algorithm"] == "fsrs6"
    assert fsrs_data["scheduled_interval_days"] >= 1
    assert 0.0 <= fsrs_data["retrievability"] <= 1.0
    assert fsrs_data["item"]["repetition"] == 1

    due_after_fsrs = await client.get("/api/v1/vocab?due_only=true", headers=user.headers)
    assert due_after_fsrs.status_code == 200, due_after_fsrs.text
    assert due_after_fsrs.json()["total"] == 1
    assert due_after_fsrs.json()["items"][0]["id"] == w2_id

    sm2_pass = await client.post(
        f"/api/v1/vocab/{w2_id}/review",
        json={"rating": 3, "algorithm": "sm2"},
        headers=idem_headers(user.access_token),
    )
    assert sm2_pass.status_code == 200, sm2_pass.text
    assert sm2_pass.json()["algorithm"] == "sm2"
    assert sm2_pass.json()["item"]["repetition"] == 1
    assert sm2_pass.json()["item"]["interval_days"] == 1

    last_review: dict[str, object] = {}
    for _ in range(5):
        fail_resp = await client.post(
            f"/api/v1/vocab/{w2_id}/review",
            json={"rating": 1, "algorithm": "sm2"},
            headers=idem_headers(user.access_token),
        )
        assert fail_resp.status_code == 200, fail_resp.text
        last_review = fail_resp.json()["item"]

    assert last_review["consecutive_failures"] == 5
    assert last_review["is_leech"] is True
    assert last_review["easiness_factor"] == pytest.approx(1.3)


async def test_placement_cat_15_questions_persists_elo_and_level(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Placement CAT User")

    start_resp = await client.post(
        "/api/v1/placement/start",
        json={"total_questions": 15},
        headers=idem_headers(user.access_token),
    )
    assert start_resp.status_code == 201, start_resp.text
    state = start_resp.json()
    session_id = state["id"]
    assert state["questions_completed"] == 0
    assert state["total_questions"] == 15
    assert state["is_finished"] is False
    assert state["next_exercise"] is not None

    get_resp = await client.get(f"/api/v1/placement/{session_id}", headers=user.headers)
    assert get_resp.status_code == 200, get_resp.text
    assert get_resp.json()["id"] == session_id

    last_exercise_id = str(state["next_exercise"]["id"])
    for step in range(15):
        next_ex = state["next_exercise"]
        assert next_ex is not None
        exercise_id = str(next_ex["id"])
        last_exercise_id = exercise_id
        correct_answer = await db_conn.fetchval(
            "SELECT correct_answer FROM exercises WHERE id = $1",
            UUID(exercise_id),
        )
        assert isinstance(correct_answer, str)
        submitted = correct_answer if step % 4 != 3 else "completely wrong answer"
        ans_resp = await client.post(
            f"/api/v1/placement/{session_id}/answer",
            json={
                "exercise_id": exercise_id,
                "user_answer": submitted,
                "response_time_seconds": 3.5,
            },
            headers=idem_headers(user.access_token),
        )
        assert ans_resp.status_code == 200, ans_resp.text
        state = ans_resp.json()

    assert state["is_finished"] is True
    assert state["questions_completed"] == 15
    assert len(state["answers_history"]) == 15
    assert state["next_exercise"] is None
    assert state["completed_at"] is not None

    me_resp = await client.get("/api/v1/auth/me", headers=user.headers)
    assert me_resp.status_code == 200, me_resp.text
    profile = me_resp.json()
    assert profile["elo_rating"] == state["current_estimated_elo"]
    assert profile["current_level"] == state["estimated_cefr_level"]

    extra_resp = await client.post(
        f"/api/v1/placement/{session_id}/answer",
        json={
            "exercise_id": last_exercise_id,
            "user_answer": "late answer",
            "response_time_seconds": 2.0,
        },
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(extra_resp, 409, "PLACEMENT_ALREADY_FINISHED")


async def test_grammar_dag_detects_weak_prerequisites_and_blocks_client_overwrite(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Grammar DAG User")

    overwrite_resp = await client.put(
        "/api/v1/lessons/grammar/present_simple",
        json={"mastery": 1.0},
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(overwrite_resp, 404, "ROUTE_NOT_FOUND")

    node_rows = await db_conn.fetch(
        "SELECT id, code FROM knowledge_nodes WHERE code = ANY($1::varchar[])",
        ["present_simple", "past_simple", "present_perfect"],
    )
    node_id_by_code = {str(r["code"]): r["id"] for r in node_rows}
    for code, mastery in (
        ("present_simple", 0.90),
        ("past_simple", 0.50),
        ("present_perfect", 0.40),
    ):
        await db_conn.execute(
            "INSERT INTO user_knowledge_mastery (user_id, node_id, mastery) "
            "VALUES ($1, $2, $3) "
            "ON CONFLICT (user_id, node_id) DO UPDATE SET mastery = EXCLUDED.mastery",
            user.user_id,
            node_id_by_code[code],
            mastery,
        )

    graph_resp = await client.get("/api/v1/lessons/grammar", headers=user.headers)
    assert graph_resp.status_code == 200, graph_resp.text
    graph = graph_resp.json()
    assert len(graph["nodes"]) == 10
    assert len(graph["edges"]) == 14
    by_code = {n["code"]: n for n in graph["nodes"]}
    node = by_code["present_perfect"]
    assert node["mastery"] == pytest.approx(0.40)
    assert "past_simple" in node["weak_prerequisite_codes"]
    assert "present_simple" not in node["weak_prerequisite_codes"]


async def _handle_speaking_slot(
    client: httpx.AsyncClient,
    access_token: str,
    lesson_id: str,
    hearts_before: int,
    expected_transcript: str,
) -> dict[str, object]:
    silence_resp = await client.post(
        f"/api/v1/lessons/{lesson_id}/pronunciation",
        json={
            "accuracy_score": 0,
            "mispronounced_phonemes": [],
            "is_silent_or_noise": True,
        },
        headers=idem_headers(access_token),
    )
    assert silence_resp.status_code == 200, silence_resp.text
    silence_session = silence_resp.json()["session"]
    assert silence_session["state"] == "in_progress"
    assert silence_session["has_used_silence_forgiveness"] is True
    assert silence_session["remaining_hearts"] == hearts_before

    pass_resp = await client.post(
        f"/api/v1/lessons/{lesson_id}/pronunciation",
        json={
            "accuracy_score": 92,
            "transcript": expected_transcript,
            "mispronounced_phonemes": [],
            "is_silent_or_noise": False,
        },
        headers=idem_headers(access_token),
    )
    assert pass_resp.status_code == 200, pass_resp.text
    pass_data = pass_resp.json()
    assert pass_data["is_correct"] is True
    assert pass_data["session"]["state"] == "feedback_good"
    return pass_data["session"]


async def _verify_post_lesson_rewards(
    client: httpx.AsyncClient,
    user_id: str,
    headers: dict[str, str],
    lesson_id: str,
    xp_earned: int,
) -> None:
    ledger_resp = await client.get("/api/v1/economy/ledger", headers=headers)
    assert ledger_resp.status_code == 200, ledger_resp.text
    lesson_entries = [
        entry
        for entry in ledger_resp.json()["entries"]
        if entry["operation_type"] == "lesson_reward" and entry["reference_entity_id"] == lesson_id
    ]
    assert len(lesson_entries) == 1
    assert lesson_entries[0]["xp_delta"] == xp_earned
    assert lesson_entries[0]["gems_delta"] == 25

    balance_resp = await client.get("/api/v1/economy/balance", headers=headers)
    assert balance_resp.status_code == 200, balance_resp.text
    balance = balance_resp.json()
    assert balance["total_xp"] == xp_earned
    assert balance["gems"] == 25

    quests_resp = await client.get("/api/v1/economy/quests", headers=headers)
    assert quests_resp.status_code == 200, quests_resp.text
    quests = {q["action_type"]: q for q in quests_resp.json()["quests"]}
    assert quests["earn_xp"]["current_amount"] > 0
    assert quests["complete_lessons"]["current_amount"] >= 1

    league_resp = await client.get("/api/v1/economy/league", headers=headers)
    assert league_resp.status_code == 200, league_resp.text
    participants = {p["user_id"]: p for p in league_resp.json()["participants"]}
    assert user_id in participants
    assert participants[user_id]["weekly_xp"] >= xp_earned
    assert participants[user_id]["rank"] >= 1


async def test_lesson_generation_typo_silence_forgiveness_and_rewards(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Lesson Flow User", interests=["daily", "travel"])

    gen_resp = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 100},
        headers=idem_headers(user.access_token),
    )
    assert gen_resp.status_code == 201, gen_resp.text
    session = gen_resp.json()
    lesson_id = str(session["id"])
    exercises = session["exercises"]
    _assert_flow_channel_invariants(exercises)
    assert session["state"] == "in_progress"

    get_resp = await client.get(f"/api/v1/lessons/{lesson_id}", headers=user.headers)
    assert get_resp.status_code == 200, get_resp.text
    assert get_resp.json()["id"] == lesson_id

    answers_map = await _fetch_exercise_answers(db_conn, [str(ex["id"]) for ex in exercises])
    tested_typo = False
    tested_silence = False

    for slot_exercise in exercises:
        ex_id = str(slot_exercise["id"])
        ex_type = str(slot_exercise["exercise_type"])
        correct_answer, suffix = answers_map[ex_id]

        if ex_type == "speaking" and not tested_silence:
            session = await _handle_speaking_slot(
                client,
                user.access_token,
                lesson_id,
                int(session["remaining_hearts"]),
                correct_answer,
            )
            tested_silence = True
        else:
            typo_candidate = None if tested_typo else _craft_minor_typo(correct_answer, suffix)
            submitted = typo_candidate if typo_candidate is not None else correct_answer
            ans_resp = await client.post(
                f"/api/v1/lessons/{lesson_id}/answer",
                json={"user_answer": submitted, "response_time_seconds": 3.0},
                headers=idem_headers(user.access_token),
            )
            assert ans_resp.status_code == 200, ans_resp.text
            eval_data = ans_resp.json()
            assert eval_data["is_correct"] is True
            assert eval_data["session"]["state"] == "feedback_good"
            if typo_candidate is not None:
                assert eval_data["is_typo_accepted"] is True
                tested_typo = True
            session = eval_data["session"]

        next_resp = await client.post(
            f"/api/v1/lessons/{lesson_id}/next",
            headers=idem_headers(user.access_token),
        )
        assert next_resp.status_code == 200, next_resp.text
        session = next_resp.json()

    assert tested_typo is True
    assert tested_silence is True
    assert session["state"] == "completed"
    assert session["completed_at"] is not None
    assert session["correct_count"] == 7
    assert session["accuracy_ratio"] == pytest.approx(1.0)
    xp_earned = int(session["xp_earned"])
    assert xp_earned > 0

    await _verify_post_lesson_rewards(
        client,
        str(user.user_id),
        user.headers,
        lesson_id,
        xp_earned,
    )


async def test_exercise_summary_hides_distractors_and_listening_expected_text(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
) -> None:
    user = await register_user(display_name="No Leak User", interests=["daily", "travel"])
    gen_resp = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 400},
        headers=idem_headers(user.access_token),
    )
    assert gen_resp.status_code == 201, gen_resp.text
    exercises = gen_resp.json()["exercises"]
    for ex in exercises:
        assert ex["distractors"] == []
        if ex["exercise_type"] == "listening":
            assert ex["expected_text"] is None
            assert ex["audio_text"] is not None


async def test_pronunciation_requires_transcript_and_blocks_forged_accuracy(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Pronunciation Guard User")
    gen_resp = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 300},
        headers=idem_headers(user.access_token),
    )
    assert gen_resp.status_code == 201, gen_resp.text
    session = gen_resp.json()
    lesson_id = str(session["id"])
    exercises = session["exercises"]
    answers_map = await _fetch_exercise_answers(db_conn, [str(ex["id"]) for ex in exercises])

    speaking_checked = False
    for ex in exercises:
        ex_id = str(ex["id"])
        correct_answer, _ = answers_map[ex_id]
        if ex["exercise_type"] == "speaking":
            missing_tx = await client.post(
                f"/api/v1/lessons/{lesson_id}/pronunciation",
                json={
                    "accuracy_score": 100,
                    "mispronounced_phonemes": [],
                    "is_silent_or_noise": False,
                },
                headers=idem_headers(user.access_token),
            )
            assert_error_envelope(missing_tx, 422, "VALIDATION_ERROR")

            forged = await client.post(
                f"/api/v1/lessons/{lesson_id}/pronunciation",
                json={
                    "accuracy_score": 100,
                    "transcript": "completely unrelated words",
                    "mispronounced_phonemes": [],
                    "is_silent_or_noise": False,
                },
                headers=idem_headers(user.access_token),
            )
            assert forged.status_code == 200, forged.text
            forged_data = forged.json()
            assert forged_data["is_correct"] is False
            assert forged_data["xp_awarded"] == 0
            speaking_checked = True
            break

        ans_resp = await client.post(
            f"/api/v1/lessons/{lesson_id}/answer",
            json={"user_answer": correct_answer, "response_time_seconds": 2.0},
            headers=idem_headers(user.access_token),
        )
        assert ans_resp.status_code == 200, ans_resp.text
        next_resp = await client.post(
            f"/api/v1/lessons/{lesson_id}/next",
            headers=idem_headers(user.access_token),
        )
        assert next_resp.status_code == 200, next_resp.text

    assert speaking_checked is True


async def test_pregenerated_lesson_blocked_at_zero_hearts_and_reading_replay_unrewarded(
    client: httpx.AsyncClient,
    register_user: RegisterUserFn,
    db_conn: asyncpg.Connection,
) -> None:
    user = await register_user(display_name="Hearts And Reading Guard")
    await db_conn.execute(
        "UPDATE users SET hearts = 1, last_heart_regen_at = NOW() WHERE id = $1",
        user.user_id,
    )

    gen_1 = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 200},
        headers=idem_headers(user.access_token),
    )
    assert gen_1.status_code == 201, gen_1.text
    lesson_1_id = str(gen_1.json()["id"])

    gen_2 = await client.post(
        "/api/v1/lessons/generate",
        json={"corridor_margin": 200},
        headers=idem_headers(user.access_token),
    )
    assert gen_2.status_code == 201, gen_2.text
    lesson_2_id = str(gen_2.json()["id"])

    wrong_1 = await client.post(
        f"/api/v1/lessons/{lesson_1_id}/answer",
        json={"user_answer": "__definitely_wrong__", "response_time_seconds": 2.0},
        headers=idem_headers(user.access_token),
    )
    assert wrong_1.status_code == 200, wrong_1.text
    assert wrong_1.json()["session"]["remaining_hearts"] == 0

    bypass_2 = await client.post(
        f"/api/v1/lessons/{lesson_2_id}/answer",
        json={"user_answer": "anything", "response_time_seconds": 2.0},
        headers=idem_headers(user.access_token),
    )
    assert_error_envelope(bypass_2, 409, "LESSON_HEARTS_EXHAUSTED")

    passages_resp = await client.get("/api/v1/reading/passages", headers=user.headers)
    assert passages_resp.status_code == 200, passages_resp.text
    passage_id = str(passages_resp.json()["passages"][0]["id"])

    start_1 = await client.post(
        "/api/v1/reading/sessions",
        json={"passage_id": passage_id},
        headers=idem_headers(user.access_token),
    )
    assert start_1.status_code == 201, start_1.text
    session_1 = start_1.json()
    session_1_id = str(session_1["id"])
    q_ids = [
        str(q["id"])
        for g in session_1["passage"]["groups"]
        for q in g["questions"]
    ]
    q_rows = await db_conn.fetch(
        "SELECT id, correct_answer, correct_answers "
        "FROM reading_questions WHERE id = ANY($1::varchar[])",
        q_ids,
    )
    answers_payload = [
        {
            "question_id": str(r["id"]),
            "answer": str(r["correct_answer"]),
            "answers": list(r["correct_answers"]) if r["correct_answers"] else None,
        }
        for r in q_rows
    ]

    submit_1 = await client.post(
        f"/api/v1/reading/sessions/{session_1_id}/answers",
        json={"answers": answers_payload, "duration_seconds": 60},
        headers=idem_headers(user.access_token),
    )
    assert submit_1.status_code == 200, submit_1.text
    body_1 = submit_1.json()
    assert body_1["xp_earned"] > 0
    assert body_1["gems_awarded"] == 30

    bal_after_first = (await client.get("/api/v1/economy/balance", headers=user.headers)).json()

    start_2 = await client.post(
        "/api/v1/reading/sessions",
        json={"passage_id": passage_id},
        headers=idem_headers(user.access_token),
    )
    assert start_2.status_code == 201, start_2.text
    session_2_id = str(start_2.json()["id"])

    submit_2 = await client.post(
        f"/api/v1/reading/sessions/{session_2_id}/answers",
        json={"answers": answers_payload, "duration_seconds": 30},
        headers=idem_headers(user.access_token),
    )
    assert submit_2.status_code == 200, submit_2.text
    body_2 = submit_2.json()
    assert body_2["status"] == "completed"
    assert body_2["xp_earned"] == 0
    assert body_2["gems_awarded"] == 0
    assert len(body_2["evaluations"]) == len(q_ids)

    bal_after_second = (await client.get("/api/v1/economy/balance", headers=user.headers)).json()
    assert bal_after_second["total_xp"] == bal_after_first["total_xp"]
    assert bal_after_second["gems"] == bal_after_first["gems"]
