import math
import random
from collections.abc import Mapping, Sequence
from typing import Protocol

from app.domain.models import (
    ExerciseDomainModel,
    ExerciseType,
    UserDomainModel,
    VocabItemDomainModel,
)
from app.domain.rounding import clamp_int


class _FloatGenerator(Protocol):
    def random(self) -> float: ...


class _DeterministicJitter:
    def __init__(self, seed: int = 42) -> None:
        self._state = seed & 0xFFFFFFFFFFFFFFFF

    def random(self) -> float:
        self._state = (self._state + 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        z = self._state
        z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & 0xFFFFFFFFFFFFFFFF
        z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & 0xFFFFFFFFFFFFFFFF
        z = z ^ (z >> 31)
        return (z >> 11) * (1.0 / (1 << 53))


class FlowChannelLessonBuilder:
    k_pacing_offsets: tuple[int, ...] = (-60, -40, -10, 20, 50, 80, -30)
    k_lesson_exercise_count = 7
    k_min_distinct_exercise_types = 3

    @staticmethod
    def _is_eligible(
        candidate: ExerciseDomainModel,
        chosen: Sequence[ExerciseDomainModel],
        chosen_ids: set[str],
        chosen_types: set[ExerciseType],
        must_pick_new_type: bool,
    ) -> bool:
        if candidate.id in chosen_ids:
            return False
        if (
            len(chosen) >= 2
            and chosen[-1].type == candidate.type
            and chosen[-2].type == candidate.type
        ):
            return False
        return not (must_pick_new_type and candidate.type in chosen_types)

    def _score_candidate(
        self,
        candidate: ExerciseDomainModel,
        target_difficulty: int,
        user_interests_lower: set[str],
        focus_interest_lower: str | None,
        due_words_lower: set[str],
        chosen_types: set[ExerciseType],
        recent_ages: Mapping[str, int],
        generator: _FloatGenerator,
    ) -> float:
        score = float(abs(candidate.difficulty - target_difficulty))
        topic_lower = candidate.topic.lower()
        interest_codes_lower = {c.lower() for c in candidate.interest_codes}
        if topic_lower in user_interests_lower or bool(interest_codes_lower & user_interests_lower):
            score -= 30.0
        if focus_interest_lower and (
            topic_lower == focus_interest_lower or focus_interest_lower in interest_codes_lower
        ):
            score -= 45.0
        q_lower = candidate.question.lower()
        a_lower = candidate.correct_answer.lower()
        if any((w in q_lower or w in a_lower) for w in due_words_lower):
            score -= 40.0
        is_new_type = candidate.type not in chosen_types
        if is_new_type and len(chosen_types) < self.k_min_distinct_exercise_types:
            score -= 20.0
        age = recent_ages.get(candidate.id)
        if age is not None:
            if age == 0:
                score += 1000.0
            elif age <= 2:
                score += 600.0
            elif age <= 5:
                score += 300.0
            else:
                score += 120.0
        return score + generator.random() * 14.0

    def _pick_slot_candidate(
        self,
        *,
        pool: Sequence[ExerciseDomainModel],
        candidate_pool: Sequence[ExerciseDomainModel],
        chosen: Sequence[ExerciseDomainModel],
        chosen_ids: set[str],
        chosen_types: set[ExerciseType],
        slot: int,
        user_elo: int,
        user_interests_lower: set[str],
        focus_interest_lower: str | None,
        due_words_lower: set[str],
        recent_ages: Mapping[str, int],
        generator: _FloatGenerator,
    ) -> ExerciseDomainModel:
        target_difficulty = clamp_int(user_elo + self.k_pacing_offsets[slot], 100, 3000)
        remaining_slots = self.k_lesson_exercise_count - slot
        needed_types = self.k_min_distinct_exercise_types - len(chosen_types)
        must_pick_new_type = needed_types >= remaining_slots

        best_candidate: ExerciseDomainModel | None = None
        best_score = math.inf

        for candidate in pool:
            if not self._is_eligible(
                candidate,
                chosen,
                chosen_ids,
                chosen_types,
                must_pick_new_type,
            ):
                continue
            score = self._score_candidate(
                candidate,
                target_difficulty,
                user_interests_lower,
                focus_interest_lower,
                due_words_lower,
                chosen_types,
                recent_ages,
                generator,
            )
            if score < best_score:
                best_score = score
                best_candidate = candidate

        if best_candidate is not None:
            return best_candidate
        fallback = next((c for c in pool if c.id not in chosen_ids), None)
        if fallback is not None:
            return fallback
        return next(c for c in candidate_pool if c.id not in chosen_ids)

    def build_lesson(
        self,
        *,
        user: UserDomainModel,
        candidate_pool: Sequence[ExerciseDomainModel],
        due_vocab: Sequence[VocabItemDomainModel] = (),
        rng: random.Random | None = None,
        corridor_margin: int = 100,
        focus_interest: str | None = None,
        seed: int | None = None,
        recent_exercise_ages: Mapping[str, int] | None = None,
    ) -> list[ExerciseDomainModel]:
        eligible_pool = [e for e in candidate_pool if not e.requires_media]
        if not eligible_pool:
            return []
        if len(eligible_pool) <= self.k_lesson_exercise_count:
            return list(eligible_pool)

        generator: _FloatGenerator = (
            rng if rng is not None else _DeterministicJitter(seed if seed is not None else 42)
        )
        chosen: list[ExerciseDomainModel] = []
        chosen_ids: set[str] = set()
        chosen_types: set[ExerciseType] = set()

        due_words_lower = {v.word.lower() for v in due_vocab}
        user_interests_lower = {s.lower() for s in user.interests}
        focus_interest_lower = (
            focus_interest.strip().lower()
            if focus_interest is not None and focus_interest.strip()
            else None
        )
        recent_ages: Mapping[str, int] = recent_exercise_ages or {}
        user_elo = user.elo_rating

        pool: list[ExerciseDomainModel] = list(eligible_pool)
        margins = (
            corridor_margin,
            max(corridor_margin, 200),
            max(corridor_margin, 350),
            max(corridor_margin, 550),
        )
        for margin in margins:
            min_corridor = user_elo - margin
            max_corridor = user_elo + margin
            in_corridor = [e for e in eligible_pool if min_corridor <= e.difficulty <= max_corridor]
            fresh_count = sum(1 for e in in_corridor if e.id not in recent_ages)
            if fresh_count >= self.k_lesson_exercise_count:
                pool = in_corridor
                break

        for slot in range(self.k_lesson_exercise_count):
            picked = self._pick_slot_candidate(
                pool=pool,
                candidate_pool=eligible_pool,
                chosen=chosen,
                chosen_ids=chosen_ids,
                chosen_types=chosen_types,
                slot=slot,
                user_elo=user_elo,
                user_interests_lower=user_interests_lower,
                focus_interest_lower=focus_interest_lower,
                due_words_lower=due_words_lower,
                recent_ages=recent_ages,
                generator=generator,
            )
            chosen.append(picked)
            chosen_ids.add(picked.id)
            chosen_types.add(picked.type)

        return chosen


class GrammarKnowledgeGraph:
    def __init__(self, adjacency: Mapping[str, Sequence[str]] | None = None) -> None:
        self._prerequisites: dict[str, dict[str, None]] = {}
        if adjacency is not None:
            for topic, prereqs in adjacency.items():
                self._prerequisites[topic] = dict.fromkeys(prereqs)

    @classmethod
    def default_curriculum(cls) -> GrammarKnowledgeGraph:
        graph = cls()
        graph.add_topic("present_simple")
        graph.add_topic("adverbs_of_frequency", prerequisites=["present_simple"])
        graph.add_topic("present_continuous", prerequisites=["present_simple"])
        graph.add_topic("past_simple", prerequisites=["present_simple"])
        graph.add_topic("past_continuous", prerequisites=["past_simple", "present_continuous"])
        graph.add_topic("present_perfect", prerequisites=["past_simple", "present_simple"])
        graph.add_topic("past_perfect", prerequisites=["past_simple", "present_perfect"])
        graph.add_topic("conditionals_first", prerequisites=["present_simple"])
        graph.add_topic("conditionals_second", prerequisites=["past_simple", "conditionals_first"])
        graph.add_topic("passive_voice", prerequisites=["past_simple", "present_perfect"])
        return graph

    def add_topic(self, topic_id: str, *, prerequisites: Sequence[str] = ()) -> None:
        bucket = self._prerequisites.setdefault(topic_id, {})
        for prereq in prerequisites:
            bucket[prereq] = None
            self._prerequisites.setdefault(prereq, {})

    def get_topics(self) -> list[str]:
        return list(self._prerequisites)

    def get_edges(self) -> list[tuple[str, str]]:
        edges: list[tuple[str, str]] = []
        for topic, prereqs in self._prerequisites.items():
            for prereq in prereqs:
                edges.append((prereq, topic))
        return edges

    def get_immediate_prerequisites(self, topic_id: str) -> list[str]:
        prereqs = self._prerequisites.get(topic_id)
        if prereqs is None:
            return []
        return list(prereqs)

    def get_all_ancestors(self, topic_id: str) -> list[str]:
        result: dict[str, None] = {}
        queue = list(self._prerequisites.get(topic_id, {}))
        while queue:
            current = queue.pop(0)
            if current not in result:
                result[current] = None
                queue.extend(self._prerequisites.get(current, {}))
        return list(result)

    def find_weak_prerequisites(
        self,
        topic_id: str,
        topic_mastery: Mapping[str, float],
        *,
        mastery_threshold: float = 0.75,
    ) -> list[str]:
        ancestors = self.get_all_ancestors(topic_id)
        weak: list[str] = []
        for ancestor in ancestors:
            mastery = topic_mastery.get(ancestor, 0.0)
            if mastery < mastery_threshold:
                weak.append(ancestor)
        return weak
