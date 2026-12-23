import 'package:collection/collection.dart';
import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:lingua_math_core/src/models/exercise_type.dart';
import 'package:meta/meta.dart';

@immutable
final class const ExerciseDomainModel({
  required final String id,
  required final ExerciseType type,
  required final String question,
  required final String correctAnswer,
  required final List<String> acceptableAnswers,
  final List<String>? options,
  final Map<String, String>? pairs,
  final List<String>? shuffledWords,
  final String? sentence,
  final String? expectedText,
  final List<String>? targetPhonemes,
  final String? audioUrl,
  final String? audioText,
  final String? explanation,
  final String selectionMode = 'single',
  final List<String> interestCodes = const [],
  final bool requiresMedia = false,
  required final String topic,
  required final CefrLevel level,
  required final int difficulty,
  final String? requiredMorphemeSuffix,
}) {
  ExerciseDomainModel copyWith({
    String? id,
    ExerciseType? type,
    String? question,
    String? correctAnswer,
    List<String>? acceptableAnswers,
    List<String>? options,
    Map<String, String>? pairs,
    List<String>? shuffledWords,
    String? sentence,
    String? expectedText,
    List<String>? targetPhonemes,
    String? audioUrl,
    String? audioText,
    String? explanation,
    String? selectionMode,
    List<String>? interestCodes,
    bool? requiresMedia,
    String? topic,
    CefrLevel? level,
    int? difficulty,
    String? requiredMorphemeSuffix,
  }) => ExerciseDomainModel(
    id: id ?? this.id,
    type: type ?? this.type,
    question: question ?? this.question,
    correctAnswer: correctAnswer ?? this.correctAnswer,
    acceptableAnswers: acceptableAnswers != null
        ? List<String>.unmodifiable(acceptableAnswers)
        : this.acceptableAnswers,
    options: options != null
        ? List<String>.unmodifiable(options)
        : this.options,
    pairs: pairs != null ? Map<String, String>.unmodifiable(pairs) : this.pairs,
    shuffledWords: shuffledWords != null
        ? List<String>.unmodifiable(shuffledWords)
        : this.shuffledWords,
    sentence: sentence ?? this.sentence,
    expectedText: expectedText ?? this.expectedText,
    targetPhonemes: targetPhonemes != null
        ? List<String>.unmodifiable(targetPhonemes)
        : this.targetPhonemes,
    audioUrl: audioUrl ?? this.audioUrl,
    audioText: audioText ?? this.audioText,
    explanation: explanation ?? this.explanation,
    selectionMode: selectionMode ?? this.selectionMode,
    interestCodes: interestCodes != null
        ? List<String>.unmodifiable(interestCodes)
        : this.interestCodes,
    requiresMedia: requiresMedia ?? this.requiresMedia,
    topic: topic ?? this.topic,
    level: level ?? this.level,
    difficulty: (difficulty ?? this.difficulty).clamp(100, 3000),
    requiredMorphemeSuffix:
        requiredMorphemeSuffix ?? this.requiredMorphemeSuffix,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseDomainModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          question == other.question &&
          correctAnswer == other.correctAnswer &&
          const ListEquality<String>().equals(
            acceptableAnswers,
            other.acceptableAnswers,
          ) &&
          const ListEquality<String>().equals(options, other.options) &&
          const MapEquality<String, String>().equals(pairs, other.pairs) &&
          const ListEquality<String>().equals(
            shuffledWords,
            other.shuffledWords,
          ) &&
          sentence == other.sentence &&
          expectedText == other.expectedText &&
          const ListEquality<String>().equals(
            targetPhonemes,
            other.targetPhonemes,
          ) &&
          audioUrl == other.audioUrl &&
          audioText == other.audioText &&
          explanation == other.explanation &&
          selectionMode == other.selectionMode &&
          const ListEquality<String>().equals(
            interestCodes,
            other.interestCodes,
          ) &&
          requiresMedia == other.requiresMedia &&
          topic == other.topic &&
          level == other.level &&
          difficulty == other.difficulty &&
          requiredMorphemeSuffix == other.requiredMorphemeSuffix;

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    question,
    correctAnswer,
    const ListEquality<String>().hash(acceptableAnswers),
    const ListEquality<String>().hash(options),
    const MapEquality<String, String>().hash(pairs),
    const ListEquality<String>().hash(shuffledWords),
    sentence,
    expectedText,
    const ListEquality<String>().hash(targetPhonemes),
    audioUrl,
    audioText,
    explanation,
    selectionMode,
    const ListEquality<String>().hash(interestCodes),
    requiresMedia,
    topic,
    level,
    difficulty,
    requiredMorphemeSuffix,
  ]);
}
