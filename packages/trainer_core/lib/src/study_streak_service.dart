import 'trainer_repositories.dart';

class StudyStreakDaySnapshot {
  const StudyStreakDaySnapshot({
    required this.day,
    required this.sessionsCompleted,
  });

  final DateTime day;
  final int sessionsCompleted;

  bool get hasActivity => sessionsCompleted > 0;
}

class StudyStreakSnapshot {
  StudyStreakSnapshot({
    required this.currentStreakDays,
    required this.today,
    required this.monthStart,
    required this.firstWeekdayOffset,
    required List<StudyStreakDaySnapshot> monthDays,
  }) : monthDays = List<StudyStreakDaySnapshot>.unmodifiable(monthDays);

  final int currentStreakDays;
  final DateTime today;
  final DateTime monthStart;
  final int firstWeekdayOffset;
  final List<StudyStreakDaySnapshot> monthDays;
}

class StudyStreakService {
  StudyStreakService({required SettingsRepositoryBase settingsRepository})
    : _settingsRepository = settingsRepository;

  final SettingsRepositoryBase _settingsRepository;

  StudyStreakSnapshot readCurrentStreakSnapshot({
    DateTime? now,
    int? sessionsCompletedToday,
  }) {
    final resolvedNow = (now ?? DateTime.now()).toLocal();
    final today = DateTime(
      resolvedNow.year,
      resolvedNow.month,
      resolvedNow.day,
    );
    final monthStart = DateTime(today.year, today.month, 1);
    final monthEnd = DateTime(today.year, today.month + 1, 0);
    final streak = _readNormalizedStreak(today, sessionsCompletedToday);
    final days = List<StudyStreakDaySnapshot>.generate(monthEnd.day, (index) {
      final day = DateTime(monthStart.year, monthStart.month, index + 1);
      return StudyStreakDaySnapshot(
        day: day,
        sessionsCompleted: streak.sessionsOn(day),
      );
    });
    return StudyStreakSnapshot(
      currentStreakDays: streak.currentStreakDays(now: today),
      today: today,
      monthStart: monthStart,
      firstWeekdayOffset: monthStart.weekday - 1,
      monthDays: days,
    );
  }

  Future<StudyStreak> recordCompletedSessions({
    required int sessionsCompleted,
    DateTime? now,
  }) async {
    final day = (now ?? DateTime.now()).toLocal();
    final updated = _readNormalizedStreak(day, sessionsCompleted);
    await _settingsRepository.setStudyStreak(updated);
    return updated;
  }

  StudyStreak _readNormalizedStreak(DateTime day, int? sessionsCompletedToday) {
    final streak = _settingsRepository.readStudyStreak();
    final storedSessions = _settingsRepository
        .readDailySessionStats(now: day)
        .sessionsCompleted;
    final sessions =
        sessionsCompletedToday ??
        (storedSessions > streak.sessionsOn(day)
            ? storedSessions
            : streak.sessionsOn(day));
    return streak.setSessionsForDay(day: day, sessionsCompleted: sessions);
  }
}
