import 'daily_study_summary.dart';

class SessionProgressPlan {
  const SessionProgressPlan._();

  static int normalizeSessionSize(int configuredSize) {
    return configuredSize > 0 ? configuredSize : DailyStudyPlan.cardLimit;
  }

  static int cardsToFinishCurrentSession({
    required int cardsCompletedToday,
    required int sessionSize,
  }) {
    final normalizedCards = cardsCompletedToday < 0 ? 0 : cardsCompletedToday;
    final normalizedSessionSize = normalizeSessionSize(sessionSize);
    final completedInCurrentSession = normalizedCards % normalizedSessionSize;
    if (completedInCurrentSession == 0) {
      return normalizedSessionSize;
    }
    return normalizedSessionSize - completedInCurrentSession;
  }

  static int currentSessionProgress({
    required int cardsCompletedToday,
    required int sessionSize,
  }) {
    final normalizedSessionSize = normalizeSessionSize(sessionSize);
    final normalizedCards = cardsCompletedToday < 0 ? 0 : cardsCompletedToday;
    return normalizedCards % normalizedSessionSize;
  }

  static bool isSessionBoundary({
    required int cardsCompletedToday,
    required int sessionSize,
  }) {
    final normalizedCards = cardsCompletedToday < 0 ? 0 : cardsCompletedToday;
    final normalizedSessionSize = normalizeSessionSize(sessionSize);
    return normalizedCards > 0 && normalizedCards % normalizedSessionSize == 0;
  }
}
