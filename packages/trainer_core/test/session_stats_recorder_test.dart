import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_core/trainer_core.dart';
import 'helpers/training_fakes.dart';

void main() {
  test(
    'partial visits save effort but only full blocks earn sessions and streak',
    () async {
      final settings = FakeSettingsRepository();
      final recorder = SessionStatsRecorder(
        settingsRepository: settings,
        studyStreakService: StudyStreakService(settingsRepository: settings),
      );
      final now = DateTime(2026, 2, 10, 10, 30);
      for (var i = 1; i <= 5; i++) {
        final partial = await recorder.record(
          cardsCompleted: 1,
          completedToday: i,
          sessionSize: 50,
          elapsed: const Duration(seconds: 10),
          now: now,
        );
        expect(partial.sessionsCompleted, 0);
        expect(settings.readStudyStreak().sessionsOn(now), 0);
      }
      final full = await recorder.record(
        cardsCompleted: 45,
        completedToday: 50,
        sessionSize: 50,
        elapsed: const Duration(minutes: 4),
        now: now,
      );
      expect(full.sessionsCompleted, 1);
      expect(full.cardsCompleted, 50);
      expect(full.durationSeconds, 290);
      expect(settings.readStudyStreak().sessionsOn(now), 1);
      final bonus = await recorder.record(
        cardsCompleted: 50,
        completedToday: 100,
        sessionSize: 50,
        elapsed: const Duration(minutes: 5),
        now: now,
      );
      expect(bonus.sessionsCompleted, 2);
      expect(settings.readStudyStreak().sessionsOn(now), 2);
      final repeated = await recorder.record(
        cardsCompleted: 0,
        completedToday: 100,
        sessionSize: 50,
        elapsed: const Duration(minutes: 1),
        now: now,
      );
      expect(repeated.sessionsCompleted, 2);
      expect(repeated.durationSeconds, bonus.durationSeconds);
      final tomorrow = now.add(const Duration(days: 1));
      final next = await recorder.record(
        cardsCompleted: 1,
        completedToday: 1,
        sessionSize: 50,
        elapsed: const Duration(seconds: 4),
        now: tomorrow,
      );
      expect(next.sessionsCompleted, 0);
      expect(settings.readStudyStreak().sessionsOn(now), 2);
      expect(settings.readStudyStreak().sessionsOn(tomorrow), 0);
    },
  );
}
