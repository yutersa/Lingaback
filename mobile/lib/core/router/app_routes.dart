abstract final class const AppRoutes._() {
  static const String learn = '/learn';
  static const String vocab = '/vocab';
  static const String league = '/league';
  static const String profile = '/profile';

  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String placement = '/placement';
  static const String lesson = '/lesson/:lessonId';
  static const String reading = '/reading';
  static const String readingSession = '/reading/:passageId';
  static const String vocabReview = '/vocab/review';
  static const String profileLedger = '/profile/ledger';

  static String lessonPath(String lessonId) => '/lesson/$lessonId';

  static String readingSessionPath(String passageId) => '/reading/$passageId';
}
