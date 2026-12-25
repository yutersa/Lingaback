import os
from uuid import uuid7

import pytest
from pydantic import ValidationError

from app.application.placement_service import select_next_exercise
from app.domain.lesson_optimizer import FlowChannelLessonBuilder
from app.domain.models import CefrLevel, ExerciseDomainModel, ExerciseType, UserDomainModel
from app.infrastructure.db.repositories.lesson_repo import ExerciseRow
from app.schemas.lesson import LessonSkipTypeRequest
from app.schemas.placement import PlacementSkipTypeRequest


def _make_exercise(exercise_type: str, difficulty_elo: int) -> ExerciseRow:
    return ExerciseRow(
        id=uuid7(),
        exercise_type=exercise_type,
        topic="test",
        question=f"Question {exercise_type} {difficulty_elo}",
        correct_answer="answer",
        acceptable_answers=(),
        distractors=(),
        options=(),
        matching_pairs=None,
        audio_text="Hello world" if exercise_type in {"listening", "speaking"} else None,
        explanation=None,
        selection_mode="single",
        interest_codes=(),
        subtopics=(),
        requires_passage=False,
        requires_media=False,
        source_ref=None,
        required_morpheme_suffix=None,
        difficulty_elo=difficulty_elo,
        cefr_level="A2",
    )


def test_skip_type_request_schemas_restrict_values() -> None:
    lesson_req = LessonSkipTypeRequest(excluded_types=["speaking", "listening"])
    assert lesson_req.excluded_types == ["speaking", "listening"]

    placement_req = PlacementSkipTypeRequest(exercise_type="listening")
    assert placement_req.exercise_type == "listening"

    with pytest.raises(ValidationError):
        LessonSkipTypeRequest(excluded_types=[])

    with pytest.raises(ValidationError):
        LessonSkipTypeRequest.model_validate({"excluded_types": ["translation"]})

    with pytest.raises(ValidationError):
        PlacementSkipTypeRequest.model_validate({"exercise_type": "multiple_choice"})


def test_placement_select_next_exercise_respects_excluded_types() -> None:
    listening = _make_exercise("listening", 1200)
    speaking = _make_exercise("speaking", 1205)
    translation = _make_exercise("translation", 1210)
    session_id = uuid7()
    shuffle_key = os.environ.get("TEST_SHUFFLE_KEY", "unit-test-placement-key")

    picked = select_next_exercise(
        [listening, speaking, translation],
        target_difficulty=1200,
        answered_ids=set(),
        shuffle_secret=shuffle_key,
        session_id=session_id,
        excluded_types=frozenset({"listening", "speaking"}),
    )
    assert picked is not None
    assert picked.id == translation.id

    fallback = select_next_exercise(
        [listening],
        target_difficulty=1200,
        answered_ids=set(),
        shuffle_secret=shuffle_key,
        session_id=session_id,
        excluded_types=frozenset({"listening"}),
    )
    assert fallback is not None
    assert fallback.id == listening.id


def test_placement_select_next_exercise_avoids_prior_seen_and_varies_by_session() -> None:
    pool = [_make_exercise("multiple_choice", 1200 + (i % 3) * 10) for i in range(12)]
    shuffle_key = os.environ.get("TEST_SHUFFLE_KEY", "unit-test-placement-key")
    first_session = uuid7()
    first = select_next_exercise(
        pool,
        target_difficulty=1200,
        answered_ids=set(),
        shuffle_secret=shuffle_key,
        session_id=first_session,
    )
    assert first is not None
    second = select_next_exercise(
        pool,
        target_difficulty=1200,
        answered_ids=set(),
        shuffle_secret=shuffle_key,
        session_id=uuid7(),
        prior_seen_ids=frozenset({first.id}),
    )
    assert second is not None
    assert second.id != first.id


def test_lesson_builder_avoids_recently_seen_exercises_with_corridor_widening() -> None:
    user = UserDomainModel.create_new(
        id="user-1",
        email="u@example.com",
        display_name="User",
        native_language="ru",
        target_language="en",
        elo_rating=1200,
    )
    ex_types = list(ExerciseType)
    pool = [
        ExerciseDomainModel(
            id=f"near-{i}",
            type=ex_types[i % len(ex_types)],
            topic="daily",
            question=f"Near Q{i}",
            correct_answer=f"A{i}",
            acceptable_answers=(),
            difficulty=1200 + (i * 5),
            level=CefrLevel.b1,
        )
        for i in range(7)
    ] + [
        ExerciseDomainModel(
            id=f"wide-{i}",
            type=ex_types[i % len(ex_types)],
            topic="daily",
            question=f"Wide Q{i}",
            correct_answer=f"WA{i}",
            acceptable_answers=(),
            difficulty=1360 + (i * 5),
            level=CefrLevel.b1,
        )
        for i in range(7)
    ]
    builder = FlowChannelLessonBuilder()
    first = builder.build_lesson(user=user, candidate_pool=pool, seed=1)
    first_ids = {ex.id for ex in first}
    second = builder.build_lesson(
        user=user,
        candidate_pool=pool,
        seed=2,
        recent_exercise_ages={ex_id: 0 for ex_id in first_ids},
    )
    second_ids = {ex.id for ex in second}
    assert len(second_ids) == 7
    assert first_ids.isdisjoint(second_ids)
