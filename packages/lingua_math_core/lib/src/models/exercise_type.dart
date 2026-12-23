enum ExerciseType(
  final int cognitiveEloOffset,
  final double normativeSeconds,
  final double guessingProbability,
) {
  matchingPairs(-60, 18.0, 0.15),
  multipleChoice(-40, 10.0, 0.25),
  wordOrder(-10, 15.0, 0.05),
  fillBlank(10, 12.0, 0.02),
  listening(30, 15.0, 0.05),
  translation(50, 22.0, 0.0),
  speaking(70, 14.0, 0.0),
}
