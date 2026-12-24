import 'study_streak_service.dart';
import 'trainer_repositories.dart';

class SessionStatsRecorder {
  SessionStatsRecorder({
    required SettingsRepositoryBase settingsRepository,
    required StudyStreakService studyStreakService,
  }) : _settingsRepository = settingsRepository,
       _studyStreakService = studyStreakService;

  final SettingsRepositoryBase _settingsRepository;
  final StudyStreakService _studyStreakService;

  Future<DailySessionStats> record({
    required int cardsCompleted,
    required int completedToday,
    required int sessionSize,
    required Duration elapsed,
    DateTime? now,
  }) async {
    final resolvedNow = now ?? DateTime.now();
    var todayStats = _settingsRepository.readDailySessionStats(
      now: resolvedNow,
    );
    todayStats = todayStats.recordPractice(
      completedToday: completedToday,
      sessionSize: sessionSize,
      sessionDuration: cardsCompleted > 0 ? elapsed : Duration.zero,
      now: resolvedNow,
    );
    await _settingsRepository.setDailySessionStats(todayStats);
    await _studyStreakService.recordCompletedSessions(
      sessionsCompleted: todayStats.sessionsCompleted,
      now: resolvedNow,
    );
    return todayStats;
  }
}
