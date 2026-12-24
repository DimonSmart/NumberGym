import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:trainer_core/trainer_core.dart';

void main() {
  late Directory tempDir;
  late Box<CardProgress> box;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('progress_repo_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CardProgressAdapter());
    }
  });

  setUp(() async {
    box = await Hive.openBox<CardProgress>('progress_test');
  });

  tearDown(() async {
    await box.close();
    await Hive.deleteBoxFromDisk('progress_test');
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('loadAll returns entries for provided storage keys', () async {
    final repo = ProgressRepository(box);
    final ids = <ExerciseId>[
      const ExerciseId(moduleId: 'test', familyId: 'digits', variantId: '0'),
      const ExerciseId(moduleId: 'test', familyId: 'digits', variantId: '1'),
      const ExerciseId(moduleId: 'test', familyId: 'digits', variantId: '2'),
    ];
    final keys = ids.map((id) => id.storageKey).toList();
    final results = await repo.loadAll(
      keys,
      language: LearningLanguage.english,
    );

    expect(results.length, keys.length);
    expect(results.keys, containsAll(keys));
    expect(results[keys[0]]!.totalAttempts, 0);
    expect(results[keys[0]]!.totalCorrect, 0);
  });

  test('save persists progress', () async {
    final repo = ProgressRepository(box);
    const progress = CardProgress(
      learned: true,
      clusters: <CardCluster>[
        CardCluster(
          lastAnswerAt: 1000,
          correctCount: 4,
          wrongCount: 1,
          skippedCount: 0,
        ),
      ],
      learnedAt: 1000,
      firstAttemptAt: 800,
      consecutiveCorrect: 4,
    );

    const targetId = ExerciseId(
      moduleId: 'test',
      familyId: 'digits',
      variantId: '2',
    );
    await repo.save(
      targetId.storageKey,
      progress,
      language: LearningLanguage.english,
    );
    final keys = [
      const ExerciseId(
        moduleId: 'test',
        familyId: 'digits',
        variantId: '0',
      ).storageKey,
      const ExerciseId(
        moduleId: 'test',
        familyId: 'digits',
        variantId: '1',
      ).storageKey,
      targetId.storageKey,
    ];
    final results = await repo.loadAll(
      keys,
      language: LearningLanguage.english,
    );
    final stored = results[targetId.storageKey]!;

    expect(stored.learned, true);
    expect(stored.totalAttempts, 5);
    expect(stored.totalCorrect, 4);
    expect(stored.clusters.length, 1);
    expect(stored.learnedAt, 1000);
    expect(stored.firstAttemptAt, 800);
    expect(stored.consecutiveCorrect, 4);
  });

  test(
    'upgrading aggregate-only Hive records preserves known progress and exact recording survives reopen',
    () async {
      const key = 'test/digits/legacy';
      final legacy = CardProgress(
        learned: true,
        clusters: const [
          CardCluster(
            lastAnswerAt: 1000,
            correctCount: 19,
            wrongCount: 3,
            skippedCount: 1,
          ),
        ],
        learnedAt: 1000,
        firstAttemptAt: 800,
        consecutiveCorrect: 2,
      );
      await box.close();
      Hive.registerAdapter(_LegacyProgressAdapter(), override: true);
      try {
        box = await Hive.openBox<CardProgress>('progress_test');
        await ProgressRepository(
          box,
        ).save(key, legacy, language: LearningLanguage.english);
        await box.close();
      } finally {
        Hive.registerAdapter(CardProgressAdapter(), override: true);
      }
      box = await Hive.openBox<CardProgress>('progress_test');
      final repo = ProgressRepository(box);
      final restored = (await repo.loadAll([
        key,
      ], language: LearningLanguage.english))[key]!;
      expect(restored.learned, isTrue);
      expect(restored.totalAttempts, 23);
      expect(restored.hasKnownRecentAccuracy(10), isFalse);
      await repo.save(
        key,
        restored.copyWith(
          lifetimeCorrect: 41,
          lifetimeWrong: 3,
          lifetimeSkipped: 1,
          recentOutcomes: List.filled(10, true),
        ),
        language: LearningLanguage.english,
      );
      await box.close();
      box = await Hive.openBox<CardProgress>('progress_test');
      final exact = (await ProgressRepository(
        box,
      ).loadAll([key], language: LearningLanguage.english))[key]!;
      expect(exact.totalAttempts, 45);
      expect(exact.recentAccuracy(windowAttempts: 10), 1);
      expect(exact.hasKnownRecentAccuracy(10), isTrue);
    },
  );

  test('reset clears progress for language', () async {
    final repo = ProgressRepository(box);
    const progress = CardProgress(
      learned: false,
      clusters: <CardCluster>[
        CardCluster(
          lastAnswerAt: 2000,
          correctCount: 1,
          wrongCount: 0,
          skippedCount: 0,
        ),
      ],
      learnedAt: 0,
      firstAttemptAt: 2000,
    );

    const targetId = ExerciseId(
      moduleId: 'test',
      familyId: 'digits',
      variantId: '1',
    );
    await repo.save(
      targetId.storageKey,
      progress,
      language: LearningLanguage.english,
    );
    await repo.reset(language: LearningLanguage.english);
    final results = await repo.loadAll([
      const ExerciseId(
        moduleId: 'test',
        familyId: 'digits',
        variantId: '0',
      ).storageKey,
      targetId.storageKey,
    ], language: LearningLanguage.english);
    final stored = results[targetId.storageKey]!;

    expect(stored.learned, false);
    expect(stored.totalAttempts, 0);
    expect(stored.totalCorrect, 0);
    expect(stored.clusters, isEmpty);
    expect(stored.firstAttemptAt, 0);
  });

  test('reset clears only selected language', () async {
    final repo = ProgressRepository(box);
    const progress = CardProgress(
      learned: true,
      clusters: <CardCluster>[
        CardCluster(
          lastAnswerAt: 3000,
          correctCount: 2,
          wrongCount: 0,
          skippedCount: 0,
        ),
      ],
      learnedAt: 3000,
      firstAttemptAt: 3000,
    );

    const targetId = ExerciseId(
      moduleId: 'test',
      familyId: 'digits',
      variantId: '1',
    );
    await repo.save(
      targetId.storageKey,
      progress,
      language: LearningLanguage.english,
    );
    await repo.save(
      targetId.storageKey,
      progress,
      language: LearningLanguage.spanish,
    );

    await repo.reset(language: LearningLanguage.english);

    final englishResults = await repo.loadAll([
      targetId.storageKey,
    ], language: LearningLanguage.english);
    final spanishResults = await repo.loadAll([
      targetId.storageKey,
    ], language: LearningLanguage.spanish);

    expect(englishResults[targetId.storageKey]!.totalAttempts, 0);
    expect(spanishResults[targetId.storageKey]!.totalAttempts, 2);
  });
}

// The previously shipped wire layout (no ordered outcomes or lifetime totals).
class _LegacyProgressAdapter extends TypeAdapter<CardProgress> {
  @override
  int get typeId => 0;

  @override
  CardProgress read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, CardProgress value) {
    writer.writeBool(value.learned);
    writer.writeInt(value.learnedAt);
    writer.writeInt(value.firstAttemptAt);
    writer.writeInt(value.clusters.length);
    for (final cluster in value.clusters) {
      writer.writeInt(cluster.lastAnswerAt);
      writer.writeInt(cluster.correctCount);
      writer.writeInt(cluster.wrongCount);
      writer.writeInt(cluster.skippedCount);
    }
    writer.writeInt(value.consecutiveCorrect);
  }
}
