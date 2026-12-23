import 'package:collection/collection.dart';
import 'package:lingua_math_core/src/models/cefr_level.dart';
import 'package:meta/meta.dart';

enum UserSessionMode(final String wireValue) {
  microLesson('micro_lesson'),
  auto('auto'),
  longReading('long_reading');

  static UserSessionMode fromWire(String? raw) {
    for (final mode in UserSessionMode.values) {
      if (mode.wireValue == raw) return mode;
    }
    return UserSessionMode.microLesson;
  }
}

enum PresetSessionMode(final String wireValue) {
  microLesson('micro_lesson'),
  interestPreset('interest_preset'),
  longReading('long_reading');

  static PresetSessionMode fromWire(String? raw) {
    for (final mode in PresetSessionMode.values) {
      if (mode.wireValue == raw) return mode;
    }
    return PresetSessionMode.microLesson;
  }
}

abstract final class const SessionModeAdvisor._() {
  static bool shouldRecommendLongReading({
    required CefrLevel level,
    required UserSessionMode preferredMode,
  }) {
    if (preferredMode == UserSessionMode.longReading) {
      return true;
    }
    if (preferredMode == UserSessionMode.microLesson) {
      return false;
    }
    return level.difficultyTier >= CefrLevel.b2.difficultyTier;
  }
}

@immutable
final class const SessionPreset({
  required final String id,
  required final String titleRu,
  required final String titleEn,
  required final PresetSessionMode sessionMode,
  required final CefrLevel minCefrLevel,
  required final List<CefrLevel> recommendedForLevels,
  required final List<String> interestCodes,
  required final int targetDurationMinutes,
  final bool isRecommended = false,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionPreset &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          titleRu == other.titleRu &&
          titleEn == other.titleEn &&
          sessionMode == other.sessionMode &&
          minCefrLevel == other.minCefrLevel &&
          const ListEquality<CefrLevel>().equals(
            recommendedForLevels,
            other.recommendedForLevels,
          ) &&
          const ListEquality<String>().equals(
            interestCodes,
            other.interestCodes,
          ) &&
          targetDurationMinutes == other.targetDurationMinutes &&
          isRecommended == other.isRecommended;

  @override
  int get hashCode => Object.hash(
    id,
    titleRu,
    titleEn,
    sessionMode,
    minCefrLevel,
    const ListEquality<CefrLevel>().hash(recommendedForLevels),
    const ListEquality<String>().hash(interestCodes),
    targetDurationMinutes,
    isRecommended,
  );
}

@immutable
final class const ReadingParagraph({
  required final String id,
  required final String text,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingParagraph &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          text == other.text;

  @override
  int get hashCode => Object.hash(id, text);
}

@immutable
final class const ReadingQuestion({
  required final String id,
  required final int questionNumber,
  required final String text,
  final List<String>? options,
  required final CefrLevel cefrLevel,
  required final int difficultyElo,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingQuestion &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          questionNumber == other.questionNumber &&
          text == other.text &&
          const ListEquality<String>().equals(options, other.options) &&
          cefrLevel == other.cefrLevel &&
          difficultyElo == other.difficultyElo;

  @override
  int get hashCode => Object.hash(
    id,
    questionNumber,
    text,
    const ListEquality<String>().hash(options),
    cefrLevel,
    difficultyElo,
  );
}

@immutable
final class const ReadingQuestionGroup({
  required final String id,
  required final int sortOrder,
  required final String questionType,
  required final String selectionMode,
  required final String instruction,
  final String? contextTitle,
  final String? contextText,
  required final bool hasWordBank,
  required final List<String> options,
  required final List<ReadingQuestion> questions,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingQuestionGroup &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          sortOrder == other.sortOrder &&
          questionType == other.questionType &&
          selectionMode == other.selectionMode &&
          instruction == other.instruction &&
          contextTitle == other.contextTitle &&
          contextText == other.contextText &&
          hasWordBank == other.hasWordBank &&
          const ListEquality<String>().equals(options, other.options) &&
          const ListEquality<ReadingQuestion>().equals(
            questions,
            other.questions,
          );

  @override
  int get hashCode => Object.hash(
    id,
    sortOrder,
    questionType,
    selectionMode,
    instruction,
    contextTitle,
    contextText,
    hasWordBank,
    const ListEquality<String>().hash(options),
    const ListEquality<ReadingQuestion>().hash(questions),
  );
}

@immutable
final class const ReadingPassage({
  required final String id,
  required final String title,
  required final String subtitle,
  required final List<ReadingParagraph> paragraphs,
  required final int wordCount,
  required final int estimatedMinutes,
  required final String primaryInterest,
  required final List<String> interestCodes,
  required final CefrLevel cefrLevel,
  required final int difficultyElo,
  required final List<ReadingQuestionGroup> groups,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingPassage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          subtitle == other.subtitle &&
          const ListEquality<ReadingParagraph>().equals(
            paragraphs,
            other.paragraphs,
          ) &&
          wordCount == other.wordCount &&
          estimatedMinutes == other.estimatedMinutes &&
          primaryInterest == other.primaryInterest &&
          const ListEquality<String>().equals(
            interestCodes,
            other.interestCodes,
          ) &&
          cefrLevel == other.cefrLevel &&
          difficultyElo == other.difficultyElo &&
          const ListEquality<ReadingQuestionGroup>().equals(
            groups,
            other.groups,
          );

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    const ListEquality<ReadingParagraph>().hash(paragraphs),
    wordCount,
    estimatedMinutes,
    primaryInterest,
    const ListEquality<String>().hash(interestCodes),
    cefrLevel,
    difficultyElo,
    const ListEquality<ReadingQuestionGroup>().hash(groups),
  );
}
