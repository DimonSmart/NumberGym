import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:trainer_core/trainer_core.dart';

import 'verb_authoring_models.dart';

const String _verbGymModuleId = 'verb_gym';
const int _verbChoiceOptionCount = 4;
const int _minimumSameConceptOtherTenseDistractors = 2;

const List<ExerciseMode> _verbExerciseModes = <ExerciseMode>[
  ExerciseMode.speak,
  ExerciseMode.chooseFromPrompt,
  ExerciseMode.chooseFromAnswer,
  ExerciseMode.listenAndChoose,
];

TrainingAppDefinition buildVerbGymAppDefinition({
  required AppConfig config,
  required VerbRuntimeCatalog runtimeCatalog,
  Random? random,
}) {
  final resourcesByLanguage = <LearningLanguage, _VerbLanguageResources>{
    LearningLanguage.english: _VerbLanguageResources(
      profile: BaseLanguageProfile(
        language: LearningLanguage.english,
        code: 'en',
        label: 'English',
        locale: 'en-US',
        textDirection: TextDirection.ltr,
        ttsPreviewText: 'I am hungry',
        preferredSpeechLocaleId: 'en_US',
        normalizer: _normalizeLatin,
      ),
    ),
    LearningLanguage.spanish: _VerbLanguageResources(
      profile: BaseLanguageProfile(
        language: LearningLanguage.spanish,
        code: 'es',
        label: 'Spanish',
        locale: 'es-ES',
        textDirection: TextDirection.ltr,
        ttsPreviewText: 'yo tengo hambre',
        preferredSpeechLocaleId: 'es_ES',
        normalizer: _normalizeLatin,
      ),
    ),
  };

  return TrainingAppDefinition(
    config: config,
    supportedLanguages: resourcesByLanguage.keys.toList(growable: false),
    profileOf: (language) => resourcesByLanguage[language]!.profile,
    tokenizerOf: (language) => GenericMatcherTokenizer(
      resourcesByLanguage[language]!.profile.normalizer,
    ),
    statisticsDisplay: const StatisticsDisplayConfig(
      conceptDisplayMode: StatisticsConceptDisplayMode.compactGrid,
      compactGridMaxColumns: 5,
    ),
    catalog: ExerciseCatalog(
      newCardPolicy: NewCardPolicy.balancedFamilies,
      modules: <TrainingModule>[
        _VerbGymModule(
          runtimeCatalog: runtimeCatalog,
          resourcesByLanguage: resourcesByLanguage,
          defaultBaseLanguage: config.defaultBaseLanguage,
          random: random,
        ),
      ],
    ),
  );
}

class _VerbGymModule implements ContextualTrainingModule {
  _VerbGymModule({
    required this.runtimeCatalog,
    required Map<LearningLanguage, _VerbLanguageResources> resourcesByLanguage,
    required this.defaultBaseLanguage,
    Random? random,
  }) : resourcesByLanguage =
           Map<LearningLanguage, _VerbLanguageResources>.unmodifiable(
             resourcesByLanguage,
           ),
       _random = random ?? Random();

  final VerbRuntimeCatalog runtimeCatalog;
  final Map<LearningLanguage, _VerbLanguageResources> resourcesByLanguage;
  final LearningLanguage defaultBaseLanguage;
  final Random _random;

  @override
  String get moduleId => _verbGymModuleId;

  @override
  String get displayName => 'Verb Gym';

  @override
  bool supportsLanguage(LearningLanguage language) {
    return resourcesByLanguage.containsKey(language);
  }

  @override
  List<ExerciseFamily> buildFamilies(LearningLanguage language) {
    return buildFamiliesForContext(
      TrainingLanguageContext(
        baseLanguage: defaultBaseLanguage,
        learningLanguage: language,
      ),
    );
  }

  @override
  List<ExerciseFamily> buildFamiliesForContext(
    TrainingLanguageContext context,
  ) {
    final learningResources = resourcesByLanguage[context.learningLanguage];
    final baseResources = resourcesByLanguage[context.baseLanguage];
    if (learningResources == null || baseResources == null) {
      return const <ExerciseFamily>[];
    }

    final availableTenseIds = _availableTenseIds(
      learningResources: learningResources,
      baseResources: baseResources,
    );
    return <ExerciseFamily>[
      for (final tenseId in _tenseOrder)
        if (availableTenseIds.contains(tenseId)) _tenseFamilies[tenseId]!,
    ];
  }

  @override
  List<ExerciseCard> buildCards(LearningLanguage language) {
    return buildCardsForContext(
      TrainingLanguageContext(
        baseLanguage: defaultBaseLanguage,
        learningLanguage: language,
      ),
    );
  }

  @override
  List<ExerciseCard> buildCardsForContext(TrainingLanguageContext context) {
    final learningResources = resourcesByLanguage[context.learningLanguage];
    final baseResources = resourcesByLanguage[context.baseLanguage];
    if (learningResources == null || baseResources == null) {
      return const <ExerciseCard>[];
    }

    final seeds = _buildCardSeeds(
      learningResources: learningResources,
      baseResources: baseResources,
    );
    final poolById = <ExerciseId, List<_VerbCardSeed>>{};
    for (final seed in seeds) {
      poolById.putIfAbsent(seed.id, () => []).add(seed);
    }
    final index = _VerbOptionIndex(seeds);
    return [
      for (final pool in poolById.values)
        _buildPoolCard(pool, index, context.learningLanguage),
    ];
  }

  ExerciseCard _buildPoolCard(
    List<_VerbCardSeed> pool,
    _VerbOptionIndex index,
    LearningLanguage language,
  ) {
    // The existing first example retains its identity and is shown in statistics.
    // The runtime cycles the authored contexts without adding progression cards.
    var next = _random.nextInt(pool.length);
    ExerciseCard materialize(
      _VerbCardSeed seed, {
      DynamicExerciseResolver? resolve,
    }) {
      final promptOptions = _buildOptions(seed, index, answers: false);
      final role = _roleLabel(seed.role, language);
      return ExerciseCard(
        id: seed.id,
        progressId: seed.id,
        family: seed.family,
        language: language,
        displayText: seed.answerText,
        promptText: seed.answerText,
        acceptedAnswers: _acceptedAnswerVariants(seed.answerText),
        celebrationText:
            '${seed.concept.learningLabel} · ${seed.family.labelFor(language)} · $role',
        progressLabel: role,
        concept: seed.concept,
        chooseFromPrompt: ChoiceExerciseSpec(
          prompt: seed.promptText,
          correctOption: seed.answerText,
          options: _buildOptions(seed, index, answers: true),
        ),
        chooseFromAnswer: ChoiceExerciseSpec(
          prompt: seed.answerText,
          correctOption: seed.promptText,
          options: promptOptions,
        ),
        listenAndChoose: ListeningExerciseSpec(
          speechText: seed.answerText,
          correctOption: seed.promptText,
          options: promptOptions,
        ),
        dynamicResolver: resolve,
      );
    }

    return materialize(
      pool.first,
      resolve: pool.length == 1
          ? null
          : () {
              final seed = pool[next];
              next = (next + 1) % pool.length;
              return materialize(seed);
            },
    );
  }

  Set<String> _availableTenseIds({
    required _VerbLanguageResources learningResources,
    required _VerbLanguageResources baseResources,
  }) {
    final tenseIds = <String>{};
    for (final concept in runtimeCatalog.concepts) {
      for (final tenseEntry in concept.examplesByTenseAndRole.entries) {
        final hasLanguageExample = tenseEntry.value.values
            .expand((examples) => examples)
            .any(
              (example) => _hasTextForCard(
                example,
                learningResources: learningResources,
                baseResources: baseResources,
              ),
            );
        if (hasLanguageExample) {
          tenseIds.add(tenseEntry.key);
        }
      }
    }
    return tenseIds;
  }

  List<_VerbCardSeed> _buildCardSeeds({
    required _VerbLanguageResources learningResources,
    required _VerbLanguageResources baseResources,
  }) {
    final seeds = <_VerbCardSeed>[];
    for (final concept in runtimeCatalog.concepts) {
      final exerciseConcept = _exerciseConcept(
        concept,
        learningResources: learningResources,
        baseResources: baseResources,
      );
      for (final tenseEntry in concept.examplesByTenseAndRole.entries) {
        final family = _tenseFamilies[tenseEntry.key];
        if (family == null) {
          continue;
        }

        for (final roleEntry in tenseEntry.value.entries) {
          final examples = roleEntry.value;
          for (final (contextIndex, example) in examples.indexed) {
            if (!_hasTextForCard(
              example,
              learningResources: learningResources,
              baseResources: baseResources,
            )) {
              continue;
            }

            seeds.add(
              _VerbCardSeed(
                id: ExerciseId(
                  moduleId: moduleId,
                  familyId: family.id,
                  variantId:
                      '${concept.id.value}::${concept.id.value == 'there_is_problem' ? 'I' : example.role}',
                ),
                family: family,
                concept: exerciseConcept,
                conceptId: concept.id,
                tenseId: tenseEntry.key,
                role: example.role,
                contextIndex: contextIndex,
                promptText: _promptText(example, concept, baseResources),
                answerText: example.text[learningResources.profile.code]!,
              ),
            );
          }
        }
      }
    }
    return seeds;
  }

  bool _hasTextForCard(
    VerbRuntimeExample example, {
    required _VerbLanguageResources learningResources,
    required _VerbLanguageResources baseResources,
  }) {
    return example.text.containsKey(learningResources.profile.code) &&
        example.text.containsKey(baseResources.profile.code);
  }

  String _promptText(
    VerbRuntimeExample example,
    VerbRuntimeConcept concept,
    _VerbLanguageResources resources,
  ) {
    return example.text[resources.profile.code] ??
        concept.concept.meaning[resources.profile.code]?.short ??
        concept.id.value;
  }

  ExerciseConcept _exerciseConcept(
    VerbRuntimeConcept concept, {
    required _VerbLanguageResources learningResources,
    required _VerbLanguageResources baseResources,
  }) {
    return ExerciseConcept(
      id: concept.id.value,
      learningLabel: _conceptLabel(concept, learningResources),
      baseLabel: _conceptLabel(concept, baseResources),
    );
  }

  String _conceptLabel(
    VerbRuntimeConcept concept,
    _VerbLanguageResources resources,
  ) {
    return concept.concept.meaning[resources.profile.code]?.short ??
        concept.id.value;
  }

  List<String> _buildOptions(
    _VerbCardSeed seed,
    _VerbOptionIndex index, {
    required bool answers,
  }) {
    String valueOf(_VerbCardSeed candidate) =>
        answers ? candidate.answerText : candidate.promptText;
    final options = <String>[valueOf(seed)];
    // Do not present another valid translation as an incorrect distractor.
    final equivalent = answers
        ? index.answersByPrompt[_optionKey(seed.promptText)]
        : index.promptsByAnswer[_optionKey(seed.answerText)];
    final seen = <String>{_optionKey(valueOf(seed)), ...?equivalent};
    final sameRole = index.byConceptRole[(seed.conceptId, seed.role)] ?? [];
    final sameConcept = index.byConcept[seed.conceptId] ?? [];
    final otherTenses = <String>{};
    void addOtherTenses(Iterable<_VerbCardSeed> candidates) {
      final shuffled = candidates.toList()..shuffle(_random);
      for (final candidate in shuffled) {
        if (otherTenses.length >= _minimumSameConceptOtherTenseDistractors) {
          break;
        }
        if (candidate.tenseId == seed.tenseId ||
            otherTenses.contains(candidate.tenseId)) {
          continue;
        }
        final value = valueOf(candidate).trim();
        if (value.isEmpty || !seen.add(_optionKey(value))) continue;
        options.add(value);
        otherTenses.add(candidate.tenseId);
      }
    }

    addOtherTenses(sameRole.where((c) => c.contextIndex == seed.contextIndex));
    addOtherTenses(sameRole);
    addOtherTenses(sameConcept);
    final sameTenseRole = index.byTenseRole[(seed.tenseId, seed.role)] ?? [];
    for (final candidates in [
      sameTenseRole.where((c) => c.contextIndex == seed.contextIndex),
      sameTenseRole,
      index.byTense[seed.tenseId] ?? [],
      index.all,
    ]) {
      if (options.length >= _verbChoiceOptionCount) break;
      _addRandomOptions(
        options: options,
        seen: seen,
        candidates: candidates.where((c) => c.conceptId != seed.conceptId),
        valueOf: valueOf,
        maxToAdd: _verbChoiceOptionCount - options.length,
      );
    }
    return options;
  }

  int _addRandomOptions({
    required List<String> options,
    required Set<String> seen,
    required Iterable<_VerbCardSeed> candidates,
    required String Function(_VerbCardSeed candidate) valueOf,
    required int maxToAdd,
  }) {
    var added = 0;
    final shuffled = candidates.toList(growable: false)..shuffle(_random);
    for (final candidate in shuffled) {
      final value = valueOf(candidate).trim();
      if (value.isEmpty || !seen.add(_optionKey(value))) {
        continue;
      }
      options.add(value);
      added += 1;
      if (added == maxToAdd) {
        break;
      }
    }
    return added;
  }

  String _optionKey(String value) {
    return value.trim().toLowerCase();
  }
}

class _VerbOptionIndex {
  _VerbOptionIndex(this.all) {
    for (final seed in all) {
      byConcept.putIfAbsent(seed.conceptId, () => []).add(seed);
      byConceptRole
          .putIfAbsent((seed.conceptId, seed.role), () => [])
          .add(seed);
      byTense.putIfAbsent(seed.tenseId, () => []).add(seed);
      byTenseRole.putIfAbsent((seed.tenseId, seed.role), () => []).add(seed);
      final prompt = seed.promptText.trim().toLowerCase();
      final answer = seed.answerText.trim().toLowerCase();
      answersByPrompt.putIfAbsent(prompt, () => {}).add(answer);
      promptsByAnswer.putIfAbsent(answer, () => {}).add(prompt);
    }
  }
  final List<_VerbCardSeed> all;
  final byConcept = <VerbConceptId, List<_VerbCardSeed>>{};
  final byConceptRole = <(VerbConceptId, String), List<_VerbCardSeed>>{};
  final byTense = <String, List<_VerbCardSeed>>{};
  final byTenseRole = <(String, String), List<_VerbCardSeed>>{};
  final answersByPrompt = <String, Set<String>>{};
  final promptsByAnswer = <String, Set<String>>{};
}

class _VerbLanguageResources {
  const _VerbLanguageResources({required this.profile});

  final BaseLanguageProfile profile;
}

class _VerbCardSeed {
  const _VerbCardSeed({
    required this.id,
    required this.family,
    required this.concept,
    required this.conceptId,
    required this.tenseId,
    required this.role,
    required this.contextIndex,
    required this.promptText,
    required this.answerText,
  });

  final ExerciseId id;
  final ExerciseFamily family;
  final ExerciseConcept concept;
  final VerbConceptId conceptId;
  final String tenseId;
  final String role;
  final int contextIndex;
  final String promptText;
  final String answerText;
}

class _VerbTenseFamilyDefinition {
  const _VerbTenseFamilyDefinition({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.spanishLabel,
    required this.difficultyTier,
    required this.defaultDuration,
  });

  final String id;
  final String label;
  final String shortLabel;
  final String spanishLabel;
  final ExerciseDifficultyTier difficultyTier;
  final Duration defaultDuration;

  ExerciseFamily toFamily() {
    return ExerciseFamily(
      moduleId: _verbGymModuleId,
      id: id,
      label: label,
      shortLabel: shortLabel,
      difficultyTier: difficultyTier,
      defaultDuration: defaultDuration,
      supportedModes: _verbExerciseModes,
      localizedLabels: <LearningLanguage, String>{
        LearningLanguage.english: label,
        LearningLanguage.spanish: spanishLabel,
      },
    );
  }
}

const List<String> _tenseOrder = <String>[
  VerbTenseIds.presentIndicative,
  VerbTenseIds.presentPerfect,
  VerbTenseIds.preterite,
  VerbTenseIds.imperfectIndicative,
  VerbTenseIds.nearFuture,
  VerbTenseIds.futureSimple,
  VerbTenseIds.conditionalSimple,
  VerbTenseIds.presentSubjunctive,
  VerbTenseIds.imperfectSubjunctive,
];

final Map<String, ExerciseFamily> _tenseFamilies =
    <String, _VerbTenseFamilyDefinition>{
      VerbTenseIds.presentIndicative: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.presentIndicative,
        label: 'Present indicative',
        shortLabel: 'Present',
        spanishLabel: 'Presente de indicativo',
        difficultyTier: ExerciseDifficultyTier.easy,
        defaultDuration: Duration(seconds: 18),
      ),
      VerbTenseIds.presentPerfect: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.presentPerfect,
        label: 'Present perfect',
        shortLabel: 'Present perfect',
        spanishLabel: 'Pretérito perfecto compuesto',
        difficultyTier: ExerciseDifficultyTier.medium,
        defaultDuration: Duration(seconds: 20),
      ),
      VerbTenseIds.preterite: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.preterite,
        label: 'Simple past',
        shortLabel: 'Simple past',
        spanishLabel: 'Pretérito indefinido',
        difficultyTier: ExerciseDifficultyTier.medium,
        defaultDuration: Duration(seconds: 20),
      ),
      VerbTenseIds.imperfectIndicative: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.imperfectIndicative,
        label: 'Imperfect indicative',
        shortLabel: 'Imperfect',
        spanishLabel: 'Pretérito imperfecto',
        difficultyTier: ExerciseDifficultyTier.medium,
        defaultDuration: Duration(seconds: 20),
      ),
      VerbTenseIds.nearFuture: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.nearFuture,
        label: 'Near future (ir a + infinitive)',
        shortLabel: 'Near future',
        spanishLabel: 'Futuro próximo (ir a + infinitivo)',
        difficultyTier: ExerciseDifficultyTier.medium,
        defaultDuration: Duration(seconds: 20),
      ),
      VerbTenseIds.futureSimple: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.futureSimple,
        label: 'Future simple',
        shortLabel: 'Future',
        spanishLabel: 'Futuro simple',
        difficultyTier: ExerciseDifficultyTier.hard,
        defaultDuration: Duration(seconds: 22),
      ),
      VerbTenseIds.conditionalSimple: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.conditionalSimple,
        label: 'Conditional simple',
        shortLabel: 'Conditional',
        spanishLabel: 'Condicional simple',
        difficultyTier: ExerciseDifficultyTier.hard,
        defaultDuration: Duration(seconds: 22),
      ),
      VerbTenseIds.presentSubjunctive: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.presentSubjunctive,
        label: 'Present subjunctive',
        shortLabel: 'Subjunctive',
        spanishLabel: 'Presente de subjuntivo',
        difficultyTier: ExerciseDifficultyTier.hard,
        defaultDuration: Duration(seconds: 24),
      ),
      VerbTenseIds.imperfectSubjunctive: const _VerbTenseFamilyDefinition(
        id: VerbTenseIds.imperfectSubjunctive,
        label: 'Imperfect subjunctive',
        shortLabel: 'Imperfect subjunctive',
        spanishLabel: 'Imperfecto de subjuntivo',
        difficultyTier: ExerciseDifficultyTier.hard,
        defaultDuration: Duration(seconds: 24),
      ),
    }.map(
      (id, definition) =>
          MapEntry<String, ExerciseFamily>(id, definition.toFamily()),
    );

String _roleLabel(String role, LearningLanguage language) {
  if (language == LearningLanguage.spanish) {
    return const {
          'I': 'Yo',
          'You': 'Tú',
          'He': 'Él',
          'She': 'Ella',
          'YouFormal': 'Usted',
          'We': 'Nosotros',
          'YouPlural': 'Vosotros',
          'They': 'Ellos',
          'YouPluralFormal': 'Ustedes',
          'It': 'Impersonal',
        }[role] ??
        role;
  }
  return const {
        'YouFormal': 'You (formal)',
        'YouPlural': 'You (plural)',
        'YouPluralFormal': 'You (plural formal)',
        'It': 'Impersonal',
      }[role] ??
      role;
}

List<String> _acceptedAnswerVariants(String answerText) {
  return _uniqueStrings(<String>[
    answerText,
    answerText.replaceFirst(RegExp(r'[.?!]+$'), ''),
  ]);
}

List<String> _uniqueStrings(List<String> values) {
  final unique = <String>[];
  final seen = <String>{};
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    final key = trimmed.toLowerCase();
    if (seen.add(key)) {
      unique.add(trimmed);
    }
  }
  return unique;
}

String _normalizeLatin(String text) {
  final lower = text.trim().toLowerCase();
  if (lower.isEmpty) {
    return '';
  }
  var normalized = lower.replaceAll(_combiningMarksRegex, '');
  for (final entry in _latinReplacements.entries) {
    normalized = normalized.replaceAll(entry.key, entry.value);
  }
  normalized = normalized.replaceAll(RegExp(r"[^a-z0-9\s'+:.-]"), ' ');
  return normalized.replaceAll(RegExp(r'\s+'), ' ').trim();
}

final _combiningMarksRegex = RegExp(r'\p{M}+', unicode: true);

const Map<String, String> _latinReplacements = <String, String>{
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ø': 'o',
  'œ': 'oe',
  'ß': 'ss',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};
