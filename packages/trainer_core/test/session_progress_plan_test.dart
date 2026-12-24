import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_core/trainer_core.dart';

void main() {
  test('block progress is independent of visits and bonus practice', () {
    expect(
      SessionProgressPlan.currentSessionProgress(
        cardsCompletedToday: 5,
        sessionSize: 50,
      ),
      5,
    );
    expect(
      SessionProgressPlan.isSessionBoundary(
        cardsCompletedToday: 49,
        sessionSize: 50,
      ),
      isFalse,
    );
    expect(
      SessionProgressPlan.isSessionBoundary(
        cardsCompletedToday: 50,
        sessionSize: 50,
      ),
      isTrue,
    );
    expect(
      SessionProgressPlan.currentSessionProgress(
        cardsCompletedToday: 51,
        sessionSize: 50,
      ),
      1,
    );
    expect(
      SessionProgressPlan.isSessionBoundary(
        cardsCompletedToday: 100,
        sessionSize: 50,
      ),
      isTrue,
    );
  });

  test('cards to finish current session resume by 50-card blocks', () {
    expect(
      SessionProgressPlan.cardsToFinishCurrentSession(
        cardsCompletedToday: 0,
        sessionSize: 50,
      ),
      50,
    );
    expect(
      SessionProgressPlan.cardsToFinishCurrentSession(
        cardsCompletedToday: 5,
        sessionSize: 50,
      ),
      45,
    );
    expect(
      SessionProgressPlan.cardsToFinishCurrentSession(
        cardsCompletedToday: 50,
        sessionSize: 50,
      ),
      50,
    );
    expect(
      SessionProgressPlan.cardsToFinishCurrentSession(
        cardsCompletedToday: 60,
        sessionSize: 50,
      ),
      40,
    );
  });
}
