import 'five_mascot.dart';
import 'package:flutter/material.dart';
import 'package:trainer_core/trainer_core.dart'
    show TrainingFeedback, TrainingOutcome;

import '../view_models/training_feedback_view_model.dart';

class FeedbackOverlay extends StatelessWidget {
  const FeedbackOverlay({
    super.key,
    required this.feedback,
    required this.accentColor,
    this.action,
    this.animationSize = 240,
  });

  final TrainingFeedback feedback;
  final Color accentColor;
  final FiveAction? action;
  final double animationSize;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ColoredBox(
      color: theme.colorScheme.surface.withValues(alpha: 0.92),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: animationSize,
                height: animationSize,
                child: FiveMascot(
                  action ?? feedbackAction(feedback.outcome, 0),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                TrainingFeedbackViewModel.feedbackTextFor(feedback.outcome),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              if (feedback.correctAnswer case final answer?) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Correct answer: $answer',
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

FiveAction feedbackAction(
  TrainingOutcome outcome,
  int ordinal, {
  bool speech = false,
}) {
  const short = [FiveAction.nod, FiveAction.wink];
  const success = [...short, FiveAction.thumbsUp, FiveAction.fistPump];
  const retry = [FiveAction.think, FiveAction.encourage, FiveAction.showAnswer];
  final choices = speech ? short : success;
  return switch (outcome) {
    TrainingOutcome.correct => choices[ordinal % choices.length],
    TrainingOutcome.wrong => retry[ordinal % retry.length],
    TrainingOutcome.timeout => FiveAction.watch,
    TrainingOutcome.skipped => FiveAction.idle,
  };
}
