import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_core/trainer_core.dart';
import 'package:number_gym/features/training/ui/widgets/training_status_view.dart';
import 'package:number_gym/features/training/ui/view_models/training_status_view_model.dart';
import 'package:number_gym/features/training/ui/widgets/feedback_overlay.dart';

void main() {
  testWidgets('exhausted curriculum displays no repeatable session reward', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrainingStatusView(
            viewModel: TrainingStatusViewModel(
              errorMessage: null,
              sessionStats: const SessionStats(
                cardsCompleted: 17,
                duration: Duration(minutes: 2),
                durationToday: Duration(minutes: 2),
                sessionsCompletedToday: 0,
                cardsCompletedToday: 17,
                earnedSessionReward: false,
                courseCompleted: true,
                dayKey: '2026-02-01',
              ),
            ),
            onRetry: () {},
            onContinue: () {},
            onEndTraining: () {},
            showSessionSummaryFullscreen: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('All cards learned'), findsOneWidget);
    expect(find.text('Continue session'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('incorrect answer feedback reveals expected answer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedbackOverlay(
            feedback: const TrainingFeedback(
              outcome: TrainingOutcome.wrong,
              correctAnswer: 'veinticinco',
            ),
            accentColor: Colors.red,
            successAssetPrefix: 'assets/animations/success/',
            fallbackSuccessAsset: 'assets/animations/success/Success.json',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wrong'), findsOneWidget);
    expect(find.text('Correct answer: veinticinco'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
