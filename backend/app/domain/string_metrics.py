import re
from collections.abc import Sequence
from dataclasses import dataclass

from app.domain.rounding import clamp_int

_CONTRACTIONS: tuple[tuple[str, str], ...] = (
    ("i'm", "i am"),
    ("you're", "you are"),
    ("we're", "we are"),
    ("they're", "they are"),
    ("he's", "he is"),
    ("she's", "she is"),
    ("it's", "it is"),
    ("i've", "i have"),
    ("you've", "you have"),
    ("we've", "we have"),
    ("they've", "they have"),
    ("i'll", "i will"),
    ("you'll", "you will"),
    ("he'll", "he will"),
    ("she'll", "she will"),
    ("we'll", "we will"),
    ("they'll", "they will"),
    ("i'd", "i would"),
    ("you'd", "you would"),
    ("he'd", "he would"),
    ("she'd", "she would"),
    ("we'd", "we would"),
    ("they'd", "they would"),
    ("don't", "do not"),
    ("doesn't", "does not"),
    ("didn't", "did not"),
    ("can't", "cannot"),
    ("cannot", "cannot"),
    ("couldn't", "could not"),
    ("won't", "will not"),
    ("wouldn't", "would not"),
    ("isn't", "is not"),
    ("aren't", "are not"),
    ("wasn't", "was not"),
    ("weren't", "were not"),
    ("hasn't", "has not"),
    ("haven't", "have not"),
    ("hadn't", "had not"),
    ("shouldn't", "should not"),
    ("mustn't", "must not"),
)

_CONTRACTION_PATTERNS: tuple[tuple[re.Pattern[str], str], ...] = tuple(
    (re.compile(r"\b" + re.escape(k) + r"\b"), v) for k, v in _CONTRACTIONS
)
_TRAILING_PUNCT_RE = re.compile(r"[\.,!?;:]+$")
_INNER_PUNCT_RE = re.compile(r"[\.,!?;:]+")
_WHITESPACE_RE = re.compile(r"\s+")


@dataclass(frozen=True)
class NormalizationTrace:
    raw: str
    after_apostrophes: str
    after_contractions: str
    after_punctuation: str
    normalized: str


class TextNormalizer:
    def normalize_with_trace(self, text: str) -> NormalizationTrace:
        if not text:
            return NormalizationTrace(
                raw="",
                after_apostrophes="",
                after_contractions="",
                after_punctuation="",
                normalized="",
            )

        s = text.lower()
        s = s.replace("\u2019", "'").replace("\u2018", "'").replace("\u0060", "'")
        after_apostrophes = s

        for pattern, replacement in _CONTRACTION_PATTERNS:
            s = pattern.sub(replacement, s)
        after_contractions = s

        s = _TRAILING_PUNCT_RE.sub("", s)
        s = _INNER_PUNCT_RE.sub(" ", s)
        after_punctuation = s

        s = _WHITESPACE_RE.sub(" ", s).strip()
        return NormalizationTrace(
            raw=text,
            after_apostrophes=after_apostrophes,
            after_contractions=after_contractions,
            after_punctuation=after_punctuation,
            normalized=s,
        )

    def normalize(self, text: str) -> str:
        return self.normalize_with_trace(text).normalized


@dataclass(frozen=True)
class StringMatchResult:
    is_correct: bool
    has_minor_typos: bool
    accuracy_percentage: int
    needs_semantic_ai_check: bool
    edit_distance: int
    matched_answer: str


@dataclass(frozen=True)
class DpHeatmapData:
    s1: str
    s2: str
    matrix: list[list[int]]
    min_path: list[tuple[int, int]]
    had_transposition: bool
    max_distance: int


def _utf16_code_units(s: str) -> list[int]:
    encoded = s.encode("utf-16-le")
    return [encoded[i] | (encoded[i + 1] << 8) for i in range(0, len(encoded), 2)]


def _build_dp_matrix(s1: str, s2: str) -> tuple[list[list[int]], bool]:
    len1 = len(s1)
    len2 = len(s2)
    d = [[0] * (len2 + 1) for _ in range(len1 + 1)]
    for i in range(len1 + 1):
        d[i][0] = i
    for j in range(len2 + 1):
        d[0][j] = j

    had_transposition = False
    for i in range(1, len1 + 1):
        for j in range(1, len2 + 1):
            cost = 0 if s1[i - 1] == s2[j - 1] else 1
            min_val = min(d[i - 1][j - 1] + cost, d[i][j - 1] + 1, d[i - 1][j] + 1)
            if i > 1 and j > 1 and s1[i - 1] == s2[j - 2] and s1[i - 2] == s2[j - 1]:
                trans = d[i - 2][j - 2] + 1
                if trans < min_val:
                    min_val = trans
                    had_transposition = True
            d[i][j] = min_val
    return d, had_transposition


def _step_backtrack(
    s1: str,
    s2: str,
    d: list[list[int]],
    ci: int,
    cj: int,
) -> tuple[int, int] | None:
    if (
        ci > 1
        and cj > 1
        and s1[ci - 1] == s2[cj - 2]
        and s1[ci - 2] == s2[cj - 1]
        and d[ci][cj] == d[ci - 2][cj - 2] + 1
    ):
        return (ci - 2, cj - 2)
    if ci > 0 and cj > 0:
        cost = 0 if s1[ci - 1] == s2[cj - 1] else 1
        if d[ci][cj] == d[ci - 1][cj - 1] + cost:
            return (ci - 1, cj - 1)
    if ci > 0 and d[ci][cj] == d[ci - 1][cj] + 1:
        return (ci - 1, cj)
    if cj > 0:
        return (ci, cj - 1)
    return None


def _backtrack_dp_path(s1: str, s2: str, d: list[list[int]]) -> list[tuple[int, int]]:
    ci = len(s1)
    cj = len(s2)
    path: list[tuple[int, int]] = [(ci, cj)]
    while ci > 0 or cj > 0:
        nxt = _step_backtrack(s1, s2, d, ci, cj)
        if nxt is None:
            break
        ci, cj = nxt
        path.append((ci, cj))
    return path


class DamerauLevenshteinMatcher:
    def __init__(self, normalizer: TextNormalizer | None = None) -> None:
        self._normalizer = normalizer or TextNormalizer()

    @staticmethod
    def compute_distance(s1: str, s2: str) -> int:
        u1 = _utf16_code_units(s1)
        u2 = _utf16_code_units(s2)
        len1 = len(u1)
        len2 = len(u2)
        if len1 == 0:
            return len2
        if len2 == 0:
            return len1

        max_dist = len1 + len2
        d = [[0] * (len2 + 2) for _ in range(len1 + 2)]
        d[0][0] = max_dist

        for i in range(len1 + 1):
            d[i + 1][0] = max_dist
            d[i + 1][1] = i
        for j in range(len2 + 1):
            d[0][j + 1] = max_dist
            d[1][j + 1] = j

        last_row: dict[int, int] = {}
        for i in range(1, len1 + 1):
            db = 0
            char1 = u1[i - 1]
            for j in range(1, len2 + 1):
                char2 = u2[j - 1]
                i1 = last_row.get(char2, 0)
                j1 = db
                if char1 == char2:
                    db = j
                    cost = 0
                else:
                    cost = 1

                d_sub = d[i][j] + cost
                d_ins = d[i + 1][j] + 1
                d_del = d[i][j + 1] + 1
                d_trans = d[i1][j1] + (i - i1 - 1) + 1 + (j - j1 - 1)
                d[i + 1][j + 1] = min(d_sub, d_ins, d_del, d_trans)
            last_row[char1] = i

        return d[len1 + 1][len2 + 1]

    @classmethod
    def _satisfies_morpheme(
        cls,
        normalized_user: str,
        normalized_candidate: str,
        required_morpheme_suffix: str | None,
    ) -> bool:
        if not required_morpheme_suffix:
            return True
        cand_tokens = normalized_candidate.split(" ") if normalized_candidate else []
        if len(cand_tokens) <= 1:
            return not (
                normalized_candidate.endswith(required_morpheme_suffix)
                and not normalized_user.endswith(required_morpheme_suffix)
            )
        target_tokens = [tok for tok in cand_tokens if tok.endswith(required_morpheme_suffix)]
        if not target_tokens:
            return True
        user_tokens = normalized_user.split(" ") if normalized_user else []
        for target in target_tokens:
            if target in user_tokens:
                continue
            if not any(
                u.endswith(required_morpheme_suffix) and cls.compute_distance(u, target) <= 1
                for u in user_tokens
            ):
                return False
        return True

    @staticmethod
    def _is_better_match(
        result: StringMatchResult,
        best_result: StringMatchResult | None,
    ) -> bool:
        if best_result is None:
            return True
        if not best_result.is_correct and result.is_correct:
            return True
        return (
            result.is_correct == best_result.is_correct
            and result.edit_distance < best_result.edit_distance
        )

    def _evaluate_candidate(
        self,
        *,
        normalized_user: str,
        candidate: str,
        required_morpheme_suffix: str | None,
        allow_typos: bool = True,
    ) -> StringMatchResult:
        normalized_candidate = self._normalizer.normalize(candidate)
        dist = self.compute_distance(normalized_user, normalized_candidate)
        if dist == 0:
            return StringMatchResult(
                is_correct=True,
                has_minor_typos=False,
                accuracy_percentage=100,
                needs_semantic_ai_check=False,
                edit_distance=0,
                matched_answer=candidate,
            )

        is_length_eligible = len(normalized_candidate) >= 5
        satisfies_morpheme = self._satisfies_morpheme(
            normalized_user,
            normalized_candidate,
            required_morpheme_suffix,
        )
        if allow_typos and dist == 1 and is_length_eligible and satisfies_morpheme:
            return StringMatchResult(
                is_correct=True,
                has_minor_typos=True,
                accuracy_percentage=92,
                needs_semantic_ai_check=False,
                edit_distance=1,
                matched_answer=candidate,
            )
        return StringMatchResult(
            is_correct=False,
            has_minor_typos=False,
            accuracy_percentage=clamp_int(100 - dist * 20, 0, 80),
            needs_semantic_ai_check=True,
            edit_distance=dist,
            matched_answer=candidate,
        )

    def match(
        self,
        *,
        user_answer: str,
        correct_answer: str,
        acceptable_answers: Sequence[str] = (),
        required_morpheme_suffix: str | None = None,
        allow_typos: bool = True,
    ) -> StringMatchResult:
        normalized_user = self._normalizer.normalize(user_answer)
        all_candidates = [correct_answer, *acceptable_answers]
        best_result: StringMatchResult | None = None

        for candidate in all_candidates:
            result = self._evaluate_candidate(
                normalized_user=normalized_user,
                candidate=candidate,
                required_morpheme_suffix=required_morpheme_suffix,
                allow_typos=allow_typos,
            )
            if result.edit_distance == 0:
                return result
            if self._is_better_match(result, best_result):
                best_result = result

        return best_result or StringMatchResult(
            is_correct=False,
            has_minor_typos=False,
            accuracy_percentage=0,
            needs_semantic_ai_check=True,
            edit_distance=999,
            matched_answer="",
        )

    def match_multi_select(
        self,
        *,
        user_answers: Sequence[str],
        correct_answers: Sequence[str],
    ) -> StringMatchResult:
        normalized_user = {
            norm for item in user_answers if (norm := self._normalizer.normalize(item))
        }
        normalized_correct = {
            norm for item in correct_answers if (norm := self._normalizer.normalize(item))
        }
        is_exact = bool(normalized_correct) and normalized_user == normalized_correct
        joined_correct = ", ".join(correct_answers)
        if is_exact:
            return StringMatchResult(
                is_correct=True,
                has_minor_typos=False,
                accuracy_percentage=100,
                needs_semantic_ai_check=False,
                edit_distance=0,
                matched_answer=joined_correct,
            )
        return StringMatchResult(
            is_correct=False,
            has_minor_typos=False,
            accuracy_percentage=0,
            needs_semantic_ai_check=False,
            edit_distance=1,
            matched_answer=joined_correct,
        )

    @staticmethod
    def build_dp_heatmap(s1: str, s2: str) -> DpHeatmapData | None:
        len1 = len(s1)
        len2 = len(s2)
        if len1 > 25 or len2 > 25:
            return None

        d, had_transposition = _build_dp_matrix(s1, s2)
        path = _backtrack_dp_path(s1, s2, d)
        max_dist = max(len1, len2, 1)
        return DpHeatmapData(
            s1=s1,
            s2=s2,
            matrix=d,
            min_path=path,
            had_transposition=had_transposition,
            max_distance=max_dist,
        )
