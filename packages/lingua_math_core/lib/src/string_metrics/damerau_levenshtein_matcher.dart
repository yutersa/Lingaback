import 'package:lingua_math_core/src/string_metrics/text_normalizer.dart';
import 'package:meta/meta.dart';

@immutable
final class const StringMatchResult({
  required final bool isCorrect,
  required final bool hasMinorTypos,
  required final int accuracyPercentage,
  required final bool needsSemanticAiCheck,
  required final int editDistance,
  required final String matchedAnswer,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StringMatchResult &&
          runtimeType == other.runtimeType &&
          isCorrect == other.isCorrect &&
          hasMinorTypos == other.hasMinorTypos &&
          accuracyPercentage == other.accuracyPercentage &&
          needsSemanticAiCheck == other.needsSemanticAiCheck &&
          editDistance == other.editDistance &&
          matchedAnswer == other.matchedAnswer;

  @override
  int get hashCode => Object.hash(
    isCorrect,
    hasMinorTypos,
    accuracyPercentage,
    needsSemanticAiCheck,
    editDistance,
    matchedAnswer,
  );
}

final class DamerauLevenshteinMatcher({TextNormalizer? normalizer}) {
  final TextNormalizer _normalizer = normalizer ?? const TextNormalizer();

  static int computeDistance(String s1, String s2) {
    final len1 = s1.length;
    final len2 = s2.length;
    if (len1 == 0) return len2;
    if (len2 == 0) return len1;

    final d = List.generate(len1 + 2, (_) => List<int>.filled(len2 + 2, 0));
    final maxDist = len1 + len2;
    d[0][0] = maxDist;

    for (var i = 0; i <= len1; i++) {
      d[i + 1][0] = maxDist;
      d[i + 1][1] = i;
    }
    for (var j = 0; j <= len2; j++) {
      d[0][j + 1] = maxDist;
      d[1][j + 1] = j;
    }

    final lastRow = <int, int>{};

    for (var i = 1; i <= len1; i++) {
      var db = 0;
      final char1 = s1.codeUnitAt(i - 1);
      for (var j = 1; j <= len2; j++) {
        final char2 = s2.codeUnitAt(j - 1);
        final i1 = lastRow[char2] ?? 0;
        final j1 = db;
        var cost = 0;
        if (char1 == char2) {
          db = j;
        } else {
          cost = 1;
        }

        final dSub = d[i][j] + cost;
        final dIns = d[i + 1][j] + 1;
        final dDel = d[i][j + 1] + 1;
        final dTrans = d[i1][j1] + (i - i1 - 1) + 1 + (j - j1 - 1);

        var minVal = dSub < dIns ? dSub : dIns;
        if (dDel < minVal) minVal = dDel;
        if (dTrans < minVal) minVal = dTrans;

        d[i + 1][j + 1] = minVal;
      }
      lastRow[char1] = i;
    }

    return d[len1 + 1][len2 + 1];
  }

  StringMatchResult match({
    required String userAnswer,
    required String correctAnswer,
    List<String> acceptableAnswers = const [],
    String? requiredMorphemeSuffix,
  }) {
    final normalizedUser = _normalizer.normalize(userAnswer);
    final allCandidates = [correctAnswer, ...acceptableAnswers];

    StringMatchResult? bestResult;

    for (final candidate in allCandidates) {
      final normalizedCandidate = _normalizer.normalize(candidate);
      final dist = computeDistance(normalizedUser, normalizedCandidate);

      if (dist == 0) {
        return StringMatchResult(
          isCorrect: true,
          hasMinorTypos: false,
          accuracyPercentage: 100,
          needsSemanticAiCheck: false,
          editDistance: 0,
          matchedAnswer: candidate,
        );
      }

      final isLengthEligible = normalizedCandidate.length >= 5;
      final satisfiesMorpheme = _satisfiesMorpheme(
        normalizedUser: normalizedUser,
        normalizedCandidate: normalizedCandidate,
        requiredMorphemeSuffix: requiredMorphemeSuffix,
      );

      final isOneTypoAcceptable =
          dist == 1 && isLengthEligible && satisfiesMorpheme;

      final result = isOneTypoAcceptable
          ? StringMatchResult(
              isCorrect: true,
              hasMinorTypos: true,
              accuracyPercentage: 92,
              needsSemanticAiCheck: false,
              editDistance: 1,
              matchedAnswer: candidate,
            )
          : StringMatchResult(
              isCorrect: false,
              hasMinorTypos: false,
              accuracyPercentage: (100 - dist * 20).clamp(0, 80),
              needsSemanticAiCheck: true,
              editDistance: dist,
              matchedAnswer: candidate,
            );

      if (bestResult == null ||
          (!bestResult.isCorrect && result.isCorrect) ||
          (result.isCorrect == bestResult.isCorrect &&
              result.editDistance < bestResult.editDistance)) {
        bestResult = result;
      }
    }

    return bestResult ??
        const StringMatchResult(
          isCorrect: false,
          hasMinorTypos: false,
          accuracyPercentage: 0,
          needsSemanticAiCheck: true,
          editDistance: 999,
          matchedAnswer: '',
        );
  }

  StringMatchResult matchMultiSelect({
    required List<String> userAnswers,
    required List<String> correctAnswers,
  }) {
    final normalizedUser = {
      for (final item in userAnswers)
        if (_normalizer.normalize(item).isNotEmpty) _normalizer.normalize(item),
    };
    final normalizedCorrect = {
      for (final item in correctAnswers)
        if (_normalizer.normalize(item).isNotEmpty) _normalizer.normalize(item),
    };
    final isExact =
        normalizedCorrect.isNotEmpty &&
        normalizedUser.length == normalizedCorrect.length &&
        normalizedUser.containsAll(normalizedCorrect);
    final joinedCorrect = correctAnswers.join(', ');
    if (isExact) {
      return StringMatchResult(
        isCorrect: true,
        hasMinorTypos: false,
        accuracyPercentage: 100,
        needsSemanticAiCheck: false,
        editDistance: 0,
        matchedAnswer: joinedCorrect,
      );
    }
    return StringMatchResult(
      isCorrect: false,
      hasMinorTypos: false,
      accuracyPercentage: 0,
      needsSemanticAiCheck: false,
      editDistance: 1,
      matchedAnswer: joinedCorrect,
    );
  }

  static bool _satisfiesMorpheme({
    required String normalizedUser,
    required String normalizedCandidate,
    required String? requiredMorphemeSuffix,
  }) {
    if (requiredMorphemeSuffix == null || requiredMorphemeSuffix.isEmpty) {
      return true;
    }
    final candTokens = normalizedCandidate.isEmpty
        ? const <String>[]
        : normalizedCandidate.split(' ');
    if (candTokens.length <= 1) {
      if (normalizedCandidate.endsWith(requiredMorphemeSuffix) &&
          !normalizedUser.endsWith(requiredMorphemeSuffix)) {
        return false;
      }
      return true;
    }
    final targetTokens = [
      for (final token in candTokens)
        if (token.endsWith(requiredMorphemeSuffix)) token,
    ];
    if (targetTokens.isEmpty) {
      return true;
    }
    final userTokens = normalizedUser.isEmpty
        ? const <String>[]
        : normalizedUser.split(' ');
    for (final target in targetTokens) {
      if (userTokens.contains(target)) {
        continue;
      }
      final hasInflectedMatch = userTokens.any(
        (u) => u.endsWith(requiredMorphemeSuffix) && computeDistance(u, target) <= 1,
      );
      if (!hasInflectedMatch) {
        return false;
      }
    }
    return true;
  }
}
