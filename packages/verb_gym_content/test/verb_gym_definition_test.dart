import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_core/trainer_core.dart';
import 'package:verb_gym_content/verb_gym_content.dart';

void main() {
  late TrainingAppDefinition definition;
  late VerbRuntimeCatalog runtimeCatalog;

  setUpAll(() async {
    runtimeCatalog = await VerbAuthoringAssetLoader(
      bundle: _FileAssetBundle(_authoringAssetDirectory()),
    ).loadRuntimeCatalog();
    definition = buildVerbGymAppDefinition(
      config: _config,
      runtimeCatalog: runtimeCatalog,
    );
  });

  test('uses compact concept grid statistics display', () {
    expect(
      definition.statisticsDisplay.conceptDisplayMode,
      StatisticsConceptDisplayMode.compactGrid,
    );
    expect(definition.statisticsDisplay.compactGridMaxColumns, 5);
  });

  test('families are built from available verb tenses', () {
    final catalog = _catalog(
      definition,
      LearningLanguage.spanish,
      LearningLanguage.english,
    );

    expect(
      catalog.familiesByKey.keys.toSet(),
      VerbTenseIds.all.map((t) => 'verb_gym/$t').toSet(),
    );
    expect(
      catalog
          .familiesByKey['verb_gym/${VerbTenseIds.presentIndicative}']!
          .label,
      'Present indicative',
    );
    expect(
      catalog.familiesByKey['verb_gym/${VerbTenseIds.presentIndicative}']!
          .labelFor(LearningLanguage.spanish),
      'Presente de indicativo',
    );
    expect(
      catalog.familiesByKey['verb_gym/${VerbTenseIds.presentIndicative}']!
          .labelFor(LearningLanguage.english),
      'Present indicative',
    );
    expect(
      catalog.familiesByKey['verb_gym/${VerbTenseIds.preterite}']!.label,
      'Simple past',
    );
    expect(
      catalog.familiesByKey['verb_gym/${VerbTenseIds.futureSimple}']!.label,
      'Future simple',
    );
  });

  test('Spanish cards use tense as family and role as variant', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.presentIndicative,
      variantId: 'eat_meal::I',
    );

    expect(card.id.moduleId, 'verb_gym');
    expect(card.displayText, 'Normalmente, yo como en casa.');
    expect(card.promptText, 'Normalmente, yo como en casa.');
    expect(
      card.acceptedAnswers,
      containsAll(<String>[
        'Normalmente, yo como en casa.',
        'Normalmente, yo como en casa',
      ]),
    );
    expect(card.celebrationText, 'comer en casa · Presente de indicativo · Yo');
    expect(card.concept, isNotNull);
    expect(card.concept!.id, 'eat_meal');
    expect(card.concept!.learningLabel, 'comer en casa');
    expect(card.concept!.baseLabel, 'to eat at home');
    expect(card.chooseFromPrompt!.prompt, 'Normally, I eat at home.');
    expect(
      card.chooseFromPrompt!.correctOption,
      'Normalmente, yo como en casa.',
    );
    expect(card.chooseFromAnswer!.prompt, 'Normalmente, yo como en casa.');
    expect(card.chooseFromAnswer!.correctOption, 'Normally, I eat at home.');
    expect(card.listenAndChoose!.speechText, 'Normalmente, yo como en casa.');
    expect(card.listenAndChoose!.correctOption, 'Normally, I eat at home.');
  });

  test('English cards reverse the prompt and answer languages', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.spanish,
      language: LearningLanguage.english,
      familyId: VerbTenseIds.presentIndicative,
      variantId: 'eat_meal::I',
    );

    expect(card.displayText, 'Normally, I eat at home.');
    expect(card.promptText, 'Normally, I eat at home.');
  });

  test('same base and learning language is allowed', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.spanish,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.presentIndicative,
      variantId: 'eat_meal::I',
    );

    expect(card.displayText, 'Normalmente, yo como en casa.');
    expect(card.promptText, 'Normalmente, yo como en casa.');
  });

  test('Spanish cards include simple past examples', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.preterite,
      variantId: 'eat_meal::I',
    );

    expect(card.displayText, 'Ayer, yo comí en casa.');
    expect(card.promptText, 'Ayer, yo comí en casa.');
    expect(
      card.acceptedAnswers,
      containsAll(<String>['Ayer, yo comí en casa.', 'Ayer, yo comí en casa']),
    );
  });

  test('Spanish cards include future simple examples', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.futureSimple,
      variantId: 'travel_to_city::I',
    );

    expect(card.displayText, 'Dentro de dos días, yo viajaré a la ciudad.');
    expect(card.promptText, 'Dentro de dos días, yo viajaré a la ciudad.');
  });

  test('roles remain card variants instead of separate families', () {
    final catalog = _catalog(
      definition,
      LearningLanguage.spanish,
      LearningLanguage.english,
    );
    final familyIds = catalog.cards.map((card) => card.id.familyId).toSet();
    final variantIds = catalog.cards.map((card) => card.id.variantId).toSet();

    expect(familyIds, VerbTenseIds.all);
    expect(variantIds, contains('eat_meal::I'));
    expect(variantIds, contains('eat_meal::You'));
    expect(variantIds, contains('eat_meal::YouPluralFormal'));
  });

  test('answer options include the same concept in other tenses', () {
    final catalog = _catalog(
      definition,
      LearningLanguage.spanish,
      LearningLanguage.english,
    );
    final card = catalog.cards.firstWhere(
      (card) =>
          card.id.familyId == VerbTenseIds.presentIndicative &&
          card.id.variantId == 'eat_meal::I',
    );

    final options = card.chooseFromPrompt!.options;
    final sameConceptOtherTenseOptions = catalog.cards
        .where(
          (candidate) =>
              candidate.concept!.id == card.concept!.id &&
              candidate.id.familyId != card.id.familyId,
        )
        .map((candidate) => candidate.promptText)
        .where(options.contains)
        .toSet();
    final otherConceptOptions = catalog.cards
        .where((candidate) => candidate.concept!.id != card.concept!.id)
        .map((candidate) => candidate.promptText)
        .where(options.contains)
        .toSet();

    expect(options, hasLength(4));
    expect(options, contains(card.chooseFromPrompt!.correctOption));
    expect(sameConceptOtherTenseOptions, hasLength(greaterThanOrEqualTo(2)));
    expect(otherConceptOptions, hasLength(1));
  });

  test('matcher accepts generated sentence with and without final period', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.presentIndicative,
      variantId: 'eat_meal::I',
    );
    final matcher =
        AnswerMatcher(
          normalizer: definition.profileOf(LearningLanguage.spanish).normalizer,
          tokenizer: definition.tokenizerOf(LearningLanguage.spanish),
        )..reset(
          prompt: card.promptText,
          answers: card.acceptedAnswers,
          promptAliases: card.matcherConfig.promptAliases,
        );

    expect(matcher.isAcceptedAnswer('Normalmente, yo como en casa.'), isTrue);
    expect(matcher.isAcceptedAnswer('Normalmente, yo como en casa'), isTrue);
  });

  test('matcher accepts Spanish speech without accent marks or tilde', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.futureSimple,
      variantId: 'travel_to_city::I',
    );
    final matcher =
        AnswerMatcher(
          normalizer: definition.profileOf(LearningLanguage.spanish).normalizer,
          tokenizer: definition.tokenizerOf(LearningLanguage.spanish),
        )..reset(
          prompt: card.promptText,
          answers: card.acceptedAnswers,
          promptAliases: card.matcherConfig.promptAliases,
        );

    final result = matcher.applyRecognition(
      'Dentro de dos dias yo viajare a la ciudad',
    );

    expect(result.acceptedAnswer, isTrue);
    expect(matcher.isComplete, isTrue);
  });

  test('matcher accepts Spanish speech without accent over i', () {
    final card = _findCard(
      definition: definition,
      baseLanguage: LearningLanguage.english,
      language: LearningLanguage.spanish,
      familyId: VerbTenseIds.presentIndicative,
      variantId: 'come_here::I',
    );
    final matcher =
        AnswerMatcher(
          normalizer: definition.profileOf(LearningLanguage.spanish).normalizer,
          tokenizer: definition.tokenizerOf(LearningLanguage.spanish),
        )..reset(
          prompt: card.promptText,
          answers: card.acceptedAnswers,
          promptAliases: card.matcherConfig.promptAliases,
        );

    final result = matcher.applyRecognition('Por lo general yo vengo aqui');

    expect(result.acceptedAnswer, isTrue);
    expect(matcher.isComplete, isTrue);
  });

  test('matcher compares decomposed Spanish diacritics as plain letters', () {
    final matcher =
        AnswerMatcher(
          normalizer: definition.profileOf(LearningLanguage.spanish).normalizer,
          tokenizer: definition.tokenizerOf(LearningLanguage.spanish),
        )..reset(
          prompt: 'Yo viajare\u0301 a la ciudad man\u0303ana',
          answers: const <String>[],
          promptAliases: const <String>[],
        );

    final result = matcher.applyRecognition(
      'please yo viajare a la ciudad manana thanks',
    );

    expect(result.acceptedAnswer, isFalse);
    expect(result.matchedSegmentIndices, equals(const <int>[0, 1, 2, 3, 4, 5]));
    expect(matcher.isComplete, isTrue);
  });
  test('rotating examples retain one progress key per form', () async {
    final catalog = _catalog(
      definition,
      LearningLanguage.spanish,
      LearningLanguage.english,
    );
    expect(catalog.cards, hasLength(8919));
    expect(catalog.cards.map((c) => c.progressId).toSet(), hasLength(8919));
    final answersByPrompt = <String, Set<String>>{};
    final promptsByAnswer = <String, Set<String>>{};
    for (final example in runtimeCatalog.concepts.expand((c) => c.examples)) {
      final prompt = example.text['en']!.trim().toLowerCase();
      final answer = example.text['es']!.trim().toLowerCase();
      answersByPrompt.putIfAbsent(prompt, () => {}).add(answer);
      promptsByAnswer.putIfAbsent(answer, () => {}).add(prompt);
    }
    for (final card in catalog.cards) {
      expect(card.dynamicResolver, isNotNull);
      final texts = <String>{};
      final base = card;
      final concept = runtimeCatalog[VerbConceptId(card.concept!.id)]!;
      final role = card.concept!.id == 'there_is_problem'
          ? VerbRoleIds.it
          : card.id.variantId.split('::').last;
      final examples = concept.examplesByTenseAndRole[card.family.id]![role]!;
      for (var i = 0; i < examples.length; i++) {
        final resolved = base.resolveDynamic();
        expect(resolved.id, card.id);
        expect(resolved.progressId, card.progressId);
        expect(resolved.progressLabel, card.progressLabel);
        expect(resolved.celebrationText, card.celebrationText);
        expect(texts.add(resolved.promptText), isTrue);
        expect(resolved.chooseFromPrompt!.options.toSet(), hasLength(4));
        expect(resolved.chooseFromAnswer!.options.toSet(), hasLength(4));
        expect(resolved.listenAndChoose!.options.toSet(), hasLength(4));
        final correctEs = resolved.promptText.trim().toLowerCase();
        final correctEn = resolved.chooseFromPrompt!.prompt
            .trim()
            .toLowerCase();
        for (final option in resolved.chooseFromPrompt!.options) {
          final key = option.trim().toLowerCase();
          if (key != correctEs)
            expect(answersByPrompt[correctEn]!.contains(key), isFalse);
        }
        for (final option in resolved.chooseFromAnswer!.options) {
          final key = option.trim().toLowerCase();
          if (key != correctEn)
            expect(promptsByAnswer[correctEs]!.contains(key), isFalse);
        }
        expect(
          resolved.chooseFromPrompt!.options,
          contains(resolved.promptText),
        );
      }
      expect(texts, examples.map((e) => e.text['es']!).toSet());
    }
    final legacyTenses = {
      VerbTenseIds.presentIndicative,
      VerbTenseIds.preterite,
      VerbTenseIds.futureSimple,
    };
    expect(
      catalog.cards.where((c) => legacyTenses.contains(c.family.id)),
      hasLength(2973),
    );
    expect(
      catalog.cards.where((c) => c.concept!.id == 'there_is_problem'),
      hasLength(9),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));

  test(
    'first practice queue mixes eight tense families without inflating cards',
    () async {
      final manager = ProgressManager(
        progressRepository: _Repository(),
        catalog: definition.catalog,
        random: Random(4),
      );
      await manager.loadProgress(
        LearningLanguage.spanish,
        baseLanguage: LearningLanguage.english,
      );
      final families = <String>{};
      final keys = <ExerciseId>{};
      final now = DateTime(2026, 12, 24, 10);
      for (var i = 0; i < 50; i++) {
        final card = manager.pickNextCard(isEligible: (_) => true, now: now)!;
        families.add(card.family.id);
        keys.add(card.progressId);
        await manager.recordAttempt(
          progressKey: card.progressId,
          isCorrect: true,
          isSkipped: false,
          language: LearningLanguage.spanish,
          now: now,
        );
        expect(keys.length, lessThanOrEqualTo(8));
        if (i == 7) expect(families, hasLength(8));
      }
      expect(families.length, greaterThanOrEqualTo(8));
      expect(manager.dailySummary(now: now).completedToday, 50);
      final forced = manager.pickNextCard(
        isEligible: (c) => c.family.id == VerbTenseIds.preterite,
        now: now,
      )!;
      expect(forced.family.id, VerbTenseIds.preterite);
    },
  );
}

Directory _authoringAssetDirectory() {
  var directory = Directory.current;
  while (true) {
    final authoringDirectory = directory.uri
        .resolve('packages/verb_gym_content/assets/authoring/')
        .toFilePath();
    if (Directory(authoringDirectory).existsSync()) {
      return Directory(authoringDirectory);
    }

    final parent = directory.parent;
    if (parent.path == directory.path) {
      throw StateError(
        'Could not find workspace root from ${Directory.current}',
      );
    }
    directory = parent;
  }
}

class _FileAssetBundle extends CachingAssetBundle {
  _FileAssetBundle(this.directory);

  final Directory directory;

  @override
  Future<ByteData> load(String key) {
    throw UnimplementedError('String assets only');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final prefix = '$defaultVerbAuthoringAssetRoot/';
    if (!key.startsWith(prefix)) {
      throw ArgumentError.value(key, 'key', 'Unexpected asset key');
    }
    final fileName = key.substring(prefix.length);
    return File.fromUri(directory.uri.resolve(fileName)).readAsString();
  }
}

class _Repository implements ProgressRepositoryBase {
  final values = <String, CardProgress>{};
  @override
  Future<Map<String, CardProgress>> loadAll(
    List<String> storageKeys, {
    required LearningLanguage language,
  }) async => {
    for (final key in storageKeys) key: values[key] ?? CardProgress.empty,
  };
  @override
  Future<void> save(
    String storageKey,
    CardProgress value, {
    required LearningLanguage language,
  }) async {
    values[storageKey] = value;
  }

  @override
  Future<void> reset({required LearningLanguage language}) async =>
      values.clear();
}

final _catalogs = <TrainingLanguageContext, CatalogSnapshot>{};
CatalogSnapshot _catalog(
  TrainingAppDefinition definition,
  LearningLanguage learning,
  LearningLanguage base,
) => _catalogs.putIfAbsent(
  TrainingLanguageContext(baseLanguage: base, learningLanguage: learning),
  () => definition.catalog.build(learning, baseLanguage: base),
);

ExerciseCard _findCard({
  required TrainingAppDefinition definition,
  required LearningLanguage baseLanguage,
  required LearningLanguage language,
  required String familyId,
  required String variantId,
}) {
  return _catalog(definition, language, baseLanguage).cards.firstWhere(
    (card) => card.id.familyId == familyId && card.id.variantId == variantId,
  );
}

const AppConfig _config = AppConfig(
  appId: 'verb_gym_test',
  title: 'Verb Gym',
  homeTitle: 'Verb Gym',
  repositoryUrl: 'https://example.com/repo',
  privacyPolicyUrl: 'https://example.com/privacy',
  aboutTitle: 'About',
  aboutBody: 'About body',
  settingsBoxName: 'verb_gym_settings_test',
  progressBoxName: 'verb_gym_progress_test',
  heroAssetPath: 'assets/images/branding/wordmark.png',
  mascotAssetPath: 'assets/images/app_icon.png',
);
