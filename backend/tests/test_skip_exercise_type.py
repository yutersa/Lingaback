import os
from uuid import uuid7

import pytest
from pydantic import ValidationError

from app.application.placement_service import select_next_exercise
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
