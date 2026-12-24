import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_core/trainer_core.dart';

void main() {
  test('reset clears visit counters', () {
    final tracker = SessionLifecycleTracker();
    tracker.reset(now: DateTime(2026, 2, 10, 9, 0));
    tracker.incrementCompleted();
    tracker.markStatsPersisted();

    tracker.reset(now: DateTime(2026, 2, 10, 10, 0));

    expect(tracker.cardsCompleted, 0);
    expect(tracker.statsPersisted, isFalse);
  });

  test('tracks completion and safe elapsed duration', () {
    final tracker = SessionLifecycleTracker();
    final startedAt = DateTime(2026, 2, 10, 10, 0);
    tracker.reset(now: startedAt);
    tracker.incrementCompleted();

    expect(tracker.cardsCompleted, 1);
    expect(
      tracker.elapsed(now: startedAt.add(const Duration(minutes: 3))),
      const Duration(minutes: 3),
    );
    expect(
      tracker.elapsed(now: startedAt.subtract(const Duration(seconds: 1))),
      Duration.zero,
    );

    tracker.incrementCompleted();
    expect(tracker.cardsCompleted, 2);
  });
}
