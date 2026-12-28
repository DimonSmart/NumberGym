import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_gym/features/training/ui/widgets/five_mascot.dart';
import 'package:number_gym/features/training/ui/widgets/feedback_overlay.dart';
import 'package:trainer_core/trainer_core.dart';

void main() {
  test('responses fit the training timers', () {
    for (var i = 0; i < 12; i++) {
      for (final speech in [true, false]) {
        final action = feedbackAction(
          TrainingOutcome.correct,
          i,
          speech: speech,
        );
        expect(
          action.duration.inMilliseconds,
          lessThanOrEqualTo(speech ? 250 : 500),
        );
      }
      expect(feedbackAction(TrainingOutcome.timeout, i), FiveAction.watch);
    }
    expect(
      List.generate(3, (i) => feedbackAction(TrainingOutcome.wrong, i)).toSet(),
      {FiveAction.think, FiveAction.encourage, FiveAction.showAnswer},
    );
  });
  testWidgets('all actions paint, switch and stop under reduced motion', (
    tester,
  ) async {
    Widget scene(FiveAction action, bool reduced) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(child: FiveMascot(action)),
    );
    for (final action in FiveAction.values) {
      await tester.pumpWidget(scene(action, false));
      await tester.pump(action.duration ~/ 2);
      await tester.pump(action.duration);
      expect(tester.takeException(), isNull, reason: action.name);
      await tester.pumpWidget(scene(action, true));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
    }
  });
}
