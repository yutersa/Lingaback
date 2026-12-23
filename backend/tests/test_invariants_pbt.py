from datetime import UTC, datetime, timedelta

from hypothesis import given
from hypothesis import strategies as st

from app.domain.crdt import CrdtStateMerger
from app.domain.elo import EloIrtCalculator
from app.domain.gamification import HeartRegenEngine
from app.domain.models import LocalDate, UserDomainModel
from app.domain.srs import Sm2FsrsHybridEngine
from app.domain.string_metrics import DamerauLevenshteinMatcher


@given(
    t1=st.floats(min_value=0.0, max_value=100.0, allow_nan=False),
    delta=st.floats(min_value=0.0, max_value=100.0, allow_nan=False),
    stability=st.floats(min_value=0.1, max_value=100.0, allow_nan=False),
)
def test_fsrs_retention_monotonically_non_increasing(
    t1: float,
    delta: float,
    stability: float,
) -> None:
    engine = Sm2FsrsHybridEngine()
    assert engine.calculate_retention(0.0, stability) == 1.0
    r1 = engine.calculate_retention(t1, stability)
    r2 = engine.calculate_retention(t1 + delta, stability)
    u1 = engine.calculate_urgency(t1, stability)
    assert 0.0 <= r2 <= r1 <= 1.0
    assert 0.0 <= u1 <= 1.0


@given(
    ru=st.integers(min_value=100, max_value=3000),
    re=st.integers(min_value=100, max_value=3000),
    is_correct=st.booleans(),
    cal=st.integers(min_value=0, max_value=50),
)
def test_elo_bounds_and_fisher_peak(
    ru: int,
    re: int,
    is_correct: bool,
    cal: int,
) -> None:
    calc = EloIrtCalculator()
    expected = calc.calculate_expected_score(ru, re)
    fisher = calc.calculate_fisher_information(ru, re)
    new_elo = calc.calculate_new_elo(
        current_user_elo=ru,
        exercise_difficulty=re,
        is_correct=is_correct,
        calibration_exercises_completed=cal,
    )
    assert 0.0 < expected < 1.0
    assert 0.0 < fisher <= 1.0 + 1e-12
    assert 100 <= new_elo <= 3000


@given(
    s1=st.text(alphabet="abcdexyz", min_size=0, max_size=12),
    s2=st.text(alphabet="abcdexyz", min_size=0, max_size=12),
)
def test_damerau_levenshtein_metric_properties(s1: str, s2: str) -> None:
    assert DamerauLevenshteinMatcher.compute_distance(s1, s1) == 0
    d12 = DamerauLevenshteinMatcher.compute_distance(s1, s2)
    d21 = DamerauLevenshteinMatcher.compute_distance(s2, s1)
    assert d12 >= 0
    assert d12 == d21


@given(
    xp1=st.integers(min_value=0, max_value=50000),
    gems1=st.integers(min_value=0, max_value=10000),
    streak1=st.integers(min_value=0, max_value=100),
    xp2=st.integers(min_value=0, max_value=50000),
    gems2=st.integers(min_value=0, max_value=10000),
    streak2=st.integers(min_value=0, max_value=100),
    freezes=st.integers(min_value=0, max_value=2),
)
def test_crdt_idempotence_and_monotonicity(
    xp1: int,
    gems1: int,
    streak1: int,
    xp2: int,
    gems2: int,
    streak2: int,
    freezes: int,
) -> None:
    merger = CrdtStateMerger()
    base = UserDomainModel.create_new(
        id="u",
        email="u@e",
        display_name="u",
        native_language="ru",
        target_language="en",
    )
    a = base.copy_with(
        total_xp=xp1,
        gems=gems1,
        current_streak=streak1,
        longest_streak=streak1,
        streak_freezes=freezes,
        interests=("travel",),
        last_played_date=LocalDate(2026, 10, 14),
    )
    b = base.copy_with(
        total_xp=xp2,
        gems=gems2,
        current_streak=streak2,
        longest_streak=streak2,
        streak_freezes=freezes,
        interests=("science",),
        last_played_date=LocalDate(2026, 10, 14),
    )
    assert merger.merge_user_state(local=a, remote=a) == a
    merged = merger.merge_user_state(local=a, remote=b)
    assert merged.total_xp == max(xp1, xp2)
    assert merged.gems == max(gems1, gems2)
    assert merged.current_streak == max(streak1, streak2)
    assert set(merged.interests) == {"travel", "science"}


@given(
    initial_hearts=st.integers(min_value=0, max_value=5),
    hours=st.integers(min_value=0, max_value=48),
)
def test_heart_regen_always_bounded(initial_hearts: int, hours: int) -> None:
    t0 = datetime(2026, 10, 14, 12, 0, tzinfo=UTC)
    user = UserDomainModel.create_new(
        id="u",
        email="u@e",
        display_name="u",
        native_language="ru",
        target_language="en",
    ).copy_with(
        hearts=initial_hearts,
        last_heart_regen_time_utc=t0 if initial_hearts < 5 else None,
    )
    updated = HeartRegenEngine().evaluate_heart_regeneration(user, t0 + timedelta(hours=hours))
    assert 0 <= updated.hearts <= 5
