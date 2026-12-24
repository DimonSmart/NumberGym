import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:number_gym_content/number_gym_content.dart';
import 'package:trainer_core/trainer_core.dart';

class _Repository implements ProgressRepositoryBase {
  final progress = <String, CardProgress>{};

  @override
  Future<Map<String, CardProgress>> loadAll(
    List<String> storageKeys, {
    required LearningLanguage language,
  }) async => {
    for (final key in storageKeys) key: progress[key] ?? CardProgress.empty,
  };

  @override
  Future<void> save(
    String storageKey,
    CardProgress value, {
    required LearningLanguage language,
  }) async {
    progress[storageKey] = value;
  }

  @override
  Future<void> reset({required LearningLanguage language}) async =>
      progress.clear();
}

void main() {
  test(
    'real NumberGym catalog keeps a small active queue and rewards accurate early practice',
    () async {
      final results = <int>[];
      for (var seed = 0; seed < 30; seed++) {
        final manager = ProgressManager(
          progressRepository: _Repository(),
          catalog: ExerciseCatalog(
            modules: [NumberGymModule(random: Random(seed))],
          ),
          random: Random(seed),
        );
        await manager.loadProgress(LearningLanguage.spanish);
        expect(manager.totalCards, 263);
        for (var step = 0; step < 160; step++) {
          final day = DateTime(2026, 2, 1 + step ~/ 50, 12, step % 50);
          final card = manager.pickNextCard(isEligible: (_) => true, now: day)!;
          final result = await manager.recordAttempt(
            progressKey: card.progressId,
            isCorrect: true,
            isSkipped: false,
            language: LearningLanguage.spanish,
            now: day,
          );
          final started = manager.cards.where((card) {
            final p = manager.progressFor(card.progressId);
            return !p.learned && p.totalAttempts > 0;
          }).length;
          expect(started, lessThanOrEqualTo(8));
          expect(
            manager.dailySummary(now: day).newCardsToday,
            lessThanOrEqualTo(15),
          );
          if (result.learned) {
            results.add(step + 1);
            break;
          }
        }
      }
      expect(results, hasLength(30));
      results.sort();
      print(
        'First mastery, 30 perfect-answer runs, attempts min/median/max: '
        '${results.first}/${(results[14] + results[15]) / 2}/${results.last}',
      );
      expect(results.last, lessThanOrEqualTo(150));
    },
  );

  test('generated examples retain pattern labels and progress identity', () {
    final catalog = NumberGymModule(random: Random(4));
    final cards = catalog.buildCards(LearningLanguage.spanish);
    final dynamicCards = cards.where(
      (card) =>
          card.dynamicResolver != null &&
          (card.family.id.startsWith('phone') ||
              card.family.id == 'timeRandom'),
    );
    expect(dynamicCards, hasLength(49));
    for (final card in dynamicCards) {
      final generated = card.resolveDynamic();
      expect(card.progressLabel, isNotNull);
      expect(generated.progressLabel, card.progressLabel);
      expect(generated.celebrationText, card.celebrationText);
      expect(generated.progressId, card.progressId);
    }
  });
}
