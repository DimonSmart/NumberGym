import 'dart:math' as math;

import 'exercise_models.dart';
import 'learning_params.dart';
import 'training/data/card_progress.dart';

class CardLearningProgress {
  const CardLearningProgress({
    required this.answeredAttempts,
    required this.requiredAttempts,
    required this.recentAccuracy,
    required this.targetAccuracy,
    required this.learned,
    required this.exactRecentAccuracy,
  });

  factory CardLearningProgress.forCard({
    required ExerciseFamily family,
    required CardProgress progress,
    required LearningParams learningParams,
  }) => CardLearningProgress(
    answeredAttempts: progress.answeredAttempts,
    requiredAttempts: learningParams.minAttemptsToLearn,
    recentAccuracy: progress.recentAccuracy(
      windowAttempts: learningParams.recentAttemptsWindow,
    ),
    targetAccuracy: learningParams.targetAccuracyForFamily(family),
    learned: progress.learned,
    exactRecentAccuracy: progress.hasKnownRecentAccuracy(
      learningParams.recentAttemptsWindow,
    ),
  );

  final int answeredAttempts;
  final int requiredAttempts;
  final double recentAccuracy;
  final double targetAccuracy;
  final bool learned;
  final bool exactRecentAccuracy;

  double get progressValue {
    if (learned) return 1;
    final practice = requiredAttempts <= 0
        ? 1.0
        : answeredAttempts / requiredAttempts;
    final accuracy = targetAccuracy <= 0
        ? 1.0
        : recentAccuracy / targetAccuracy;
    return math.min(practice, accuracy).clamp(0.0, 0.99).toDouble();
  }

  String get label => learned ? 'Learned' : '${(progressValue * 100).floor()}%';
  String get detail {
    final accuracy = exactRecentAccuracy
        ? '${(recentAccuracy * 100).round()}% / ${(targetAccuracy * 100).round()}% accuracy'
        : 'Recent accuracy not yet known';
    return '$answeredAttempts/$requiredAttempts answers · $accuracy';
  }
}
