import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:number_gym_content/number_gym_content.dart';
import 'package:number_gym_content/src/languages/registry.dart';
import 'package:number_gym_content/src/number_gym_matcher_tokenizer.dart';
import 'package:number_gym_content/src/number_gym_speech_matcher.dart';
import 'package:trainer_core/trainer_core.dart';

AnswerMatcher _matcher(
  LearningLanguage language,
  String prompt,
  RecognitionSegmentMatcher segmentMatcher, {
  List<String> answers = const [],
}) {
  final pack = LanguageRegistry.of(language);
  return AnswerMatcher(
    normalizer: pack.normalizer,
    tokenizer: NumberGymMatcherTokenizer(pack),
  )..reset(
    prompt: prompt,
    answers: answers,
    promptAliases: const [],
    segmentMatcher: segmentMatcher,
  );
}

AnswerMatcher _cardMatcher(ExerciseCard card) => _matcher(
  card.language,
  card.promptText,
  card.matcherConfig.segmentMatcher!,
  answers: card.acceptedAnswers,
);

void _expectResult(AnswerMatcher matcher, String input, bool correct) {
  expect(matcher.wouldCompleteWith(input), correct, reason: input);
  expect(matcher.matchedTokens, everyElement(false), reason: 'preview is pure');
  matcher.applyRecognition(input);
  expect(matcher.isComplete, correct, reason: input);
}

void main() {
  for (final language in LearningLanguage.values) {
    group(language.name, () {
      final pack = LanguageRegistry.of(language);
      final speech = NumberGymSpeechMatcher(pack);
      final module = NumberGymModule(random: Random(5));
      test('canonical answers for every catalog card', () {
        final cards = module.buildCards(language);
        expect(cards, hasLength(263));
        for (final card in cards) {
          for (final answer in card.acceptedAnswers) {
            _expectResult(_cardMatcher(card), answer, true);
            if (answer.contains('•')) {
              _expectResult(
                _cardMatcher(card),
                answer.replaceAll('•', ' '),
                true,
              );
            }
          }
        }
      });
      test('every minute in the day and reordered negative cases', () {
        final canonical = <String>{};
        for (var h = 0; h < 24; h++) {
          for (var m = 0; m < 60; m++) {
            final time = TimeValue(hour: h, minute: m);
            final prompt = time.displayText;
            final words = pack.timeWordsConverter(time);
            expect(
              canonical.add(words),
              isTrue,
              reason: 'Duplicate time wording: $language $prompt $words',
            );
            for (final accepted in [
              words,
              prompt,
              '$h:${m.toString().padLeft(2, '0')}',
            ]) {
              _expectResult(
                _matcher(language, prompt, speech.time(time)),
                accepted,
                true,
              );
            }
            if (m < 24 && h != m) {
              _expectResult(
                _matcher(language, prompt, speech.time(time)),
                '$m:$h',
                false,
              );
            }
            if (m == 0) {
              _expectResult(
                _matcher(language, prompt, speech.time(time)),
                pack.numberWordsConverter(h),
                true,
              );
            }
          }
        }
      });
      test(
        'preserves correct phone chunks across revised previews and retries',
        () {
          final matcher = _matcher(
            language,
            '123 456 789',
            speech.phone(
              ['123', '456', '789'],
              includePrefix: false,
              countryCode: '34',
            ),
          );
          expect(
            matcher.previewRecognition('124 456 789').matchedSegmentIndices,
            [1, 2],
          );
          expect(matcher.matchedTokens, [false, false, false]);
          expect(matcher.previewRecognition('124 456').matchedSegmentIndices, [
            1,
          ]);
          matcher.applyRecognition('124456789');
          expect(matcher.matchedTokens, [false, true, true]);
          matcher.applyRecognition('124');
          expect(matcher.matchedTokens, [false, true, true]);
          expect(matcher.wouldCompleteWith('123'), true);
          expect(matcher.isComplete, false);
          matcher.applyRecognition('123');
          expect(matcher.matchedTokens, [true, true, true]);
        },
      );
      test(
        'a missing compact digit does not prevent other groups matching',
        () {
          final m = _matcher(
            language,
            '123 456 789',
            speech.phone(
              ['123', '456', '789'],
              includePrefix: false,
              countryCode: '34',
            ),
          );
          m.applyRecognition('12456789');
          expect(m.matchedTokens, [false, true, true]);
          m.applyRecognition('123');
          expect(m.isComplete, true);
          final middle = _matcher(
            language,
            '123 456 789',
            speech.phone(
              ['123', '456', '789'],
              includePrefix: false,
              countryCode: '34',
            ),
          );
          middle.applyRecognition('12345789');
          expect(middle.matchedTokens, [true, false, true]);
        },
      );
      test(
        'mixed phone grouping, separators, leading zeros and repeated groups',
        () {
          for (final input in [
            '123-045-789',
            '123045789',
            '12 3045 78 9',
            '1 2 3 0 4 5 7 8 9',
            '123 ${pack.numberWordsConverter(0)} ${pack.numberWordsConverter(45)} 789',
            '789 045 123',
          ]) {
            _expectResult(
              _matcher(
                language,
                '123 045 789',
                speech.phone(
                  ['123', '045', '789'],
                  includePrefix: false,
                  countryCode: '34',
                ),
              ),
              input,
              true,
            );
          }
          final matcher = _matcher(
            language,
            '123 045 045',
            speech.phone(
              ['123', '045', '045'],
              includePrefix: false,
              countryCode: '34',
            ),
          );
          matcher.applyRecognition('45');
          expect(matcher.matchedTokens, [false, false, false]);
          matcher.applyRecognition('045');
          expect(matcher.matchedTokens, [false, true, false]);
          matcher.applyRecognition('123 045');
          expect(matcher.isComplete, true);
        },
      );
      test(
        'full compact phone number and optional prefix, explicit wrong prefix is not credited',
        () {
          for (final input in [
            '+34123045789',
            '34 123-045-789',
            '123045789',
            '123-045-789',
          ]) {
            _expectResult(
              _matcher(
                language,
                '+34 123 045 789',
                speech.phone(
                  ['123', '045', '789'],
                  includePrefix: true,
                  countryCode: '34',
                ),
              ),
              input,
              true,
            );
          }
          final matcher = _matcher(
            language,
            '+34 123 045 789',
            speech.phone(
              ['123', '045', '789'],
              includePrefix: true,
              countryCode: '34',
            ),
          );
          matcher.applyRecognition('+35 123 045 789');
          expect(matcher.matchedTokens, [false, true, true, true]);
          matcher.applyRecognition('34');
          expect(matcher.isComplete, true);
        },
      );
      test(
        'every real phone pattern accepts independent grouping and digit words',
        () {
          final phones = module
              .buildCards(language)
              .where((c) => c.family.id.startsWith('phone'));
          for (final card in phones) {
            final digits = card.promptText.replaceAll(RegExp(r'[^0-9]'), '');
            final local = digits.substring(digits.length - 9);
            for (final input in [
              local,
              local.split('').join(' '),
              local
                  .split('')
                  .map((d) => pack.numberWordsConverter(int.parse(d)))
                  .join(' '),
              '${local.substring(0, 2)}-${local.substring(2, 5)}-${local.substring(5)}',
            ]) {
              _expectResult(_cardMatcher(card), input, true);
            }
          }
        },
      );
    });
  }

  test('independent STT examples from language audit', () {
    final cases = <LearningLanguage, List<(String, String, bool)>>{
      LearningLanguage.english: [
        ('42', 'forty-two', true),
        ('42', 'fortytwo', true),
        ('100', 'a hundred', true),
        ('1000', 'a thousand', true),
        ('1000', '1,000', true),
        ('03:15', 'a quarter past three', true),
        ('03:15', 'quarter past 3', true),
        ('03:15', '3:15 AM', true),
        ('03:15', '3:15 PM', false),
        ('03:45', 'quarter to four', true),
        ('03:45', 'quarter to 4', true),
        ('19:05', '7:05 PM', true),
        ('07:05', 'seven oh five', true),
        ('03:00', 'three o’clock', true),
        ('03:00', 'three', true),
        ('03:15', 'three', false),
        ('42', '-42', false),
        ('42', '42.5', false),
      ],
      LearningLanguage.spanish: [
        ('16', 'dieciséis', true),
        ('22', 'veintidós', true),
        ('22', 'veinti dos', true),
        ('31', 'treinta y uno', true),
        ('1000', '1.000', true),
        ('01:00', 'es la una', true),
        ('01:15', 'la una y cuarto', true),
        ('03:30', 'las tres y media', true),
        ('03:30', '3 y media', true),
        ('03:45', 'las cuatro menos cuarto', true),
        ('03:45', '4 menos cuarto', true),
        ('07:05', 'las siete y cinco', true),
        ('12:00', 'mediodía', true),
      ],
      LearningLanguage.french: [
        ('0', 'zéro', true),
        ('17', 'dix-sept', true),
        ('42', 'quarante-deux', true),
        ('71', 'soixante et onze', true),
        ('80', 'quatre-vingts', true),
        ('80', 'quatrevingts', true),
        ('81', 'quatre-vingt-un', true),
        ('200', 'deux cents', true),
        ('1000', '1 000', true),
        ('01:00', 'une heure', true),
        ('01:15', 'une heure et quart', true),
        ('03:30', '3 heures et demie', true),
        ('03:45', 'quatre heures moins le quart', true),
        ('03:45', '4 heures moins le quart', true),
        ('03:45', '3h45', true),
        ('07:05', '7 h 05', true),
        ('12:30', 'midi et demi', true),
      ],
      LearningLanguage.german: [
        ('42', 'zweiundvierzig', true),
        ('42', 'zwei und vierzig', true),
        ('100', 'hundert', true),
        ('1000', 'tausend', true),
        ('1000', '1.000', true),
        ('01:00', 'ein Uhr', true),
        ('03:30', 'halb vier', true),
        ('03:30', 'halb 4', true),
        ('03:30', '3 Uhr 30', true),
        ('03:45', 'Viertel vor vier', true),
        ('03:45', 'Viertel vor 4', true),
        ('07:05', 'sieben Uhr fünf', true),
        ('19:05', '7:05 abends', true),
      ],
      LearningLanguage.hebrew: [
        ('1', 'אחת', true),
        ('2', 'שתיים', true),
        ('11', 'אחת עשרה', true),
        ('12', 'שתים עשרה', true),
        ('21', 'עשרים ואחת', true),
        ('3000', 'שלושת אלפים', true),
        ('1000', '1,000', true),
        ('01:00', 'אחת', true),
        ('02:00', 'שתיים', true),
        ('03:30', 'שלוש וחצי', true),
        ('03:15', 'שלוש ורבע', true),
        ('03:45', 'רבע לארבע', true),
        ('07:05', 'שבע וחמש', true),
        ('03:30', '3 וחצי', true),
        ('12:00', 'שתים עשרה בצהריים', true),
        ('19:05', 'שבע וחמש בערב', true),
      ],
    };
    for (final entry in cases.entries) {
      final speech = NumberGymSpeechMatcher(LanguageRegistry.of(entry.key));
      for (final (prompt, input, correct) in entry.value) {
        final matcher = prompt.contains(':')
            ? speech.time(
                TimeValue(
                  hour: int.parse(prompt.split(':')[0]),
                  minute: int.parse(prompt.split(':')[1]),
                ),
              )
            : speech.number(int.parse(prompt));
        _expectResult(_matcher(entry.key, prompt, matcher), input, correct);
      }
    }
  });

  test(
    'reference spelling and natural phrases are not recognition-normalized',
    () {
      final en = LanguageRegistry.of(LearningLanguage.english);
      final es = LanguageRegistry.of(LearningLanguage.spanish);
      final fr = LanguageRegistry.of(LearningLanguage.french);
      final de = LanguageRegistry.of(LearningLanguage.german);
      final he = LanguageRegistry.of(LearningLanguage.hebrew);
      expect(en.numberWordsConverter(42), 'forty-two');
      expect(
        en.timeWordsConverter(const TimeValue(hour: 3, minute: 0)),
        contains("o'clock"),
      );
      expect(es.numberWordsConverter(22), 'veintidós');
      expect(
        es.timeWordsConverter(const TimeValue(hour: 1, minute: 15)),
        'la una y cuarto',
      );
      expect(fr.numberWordsConverter(0), 'zéro');
      expect(fr.numberWordsConverter(80), 'quatre-vingts');
      expect(fr.numberWordsConverter(81), 'quatre-vingt-un');
      expect(fr.numberWordsConverter(200), 'deux cents');
      expect(fr.numberWordsConverter(201), 'deux cent un');
      expect(
        fr.timeWordsConverter(const TimeValue(hour: 12, minute: 30)),
        'midi et demi',
      );
      expect(
        de.timeWordsConverter(const TimeValue(hour: 1, minute: 0)),
        'ein Uhr',
      );
      expect(
        de.timeWordsConverter(const TimeValue(hour: 3, minute: 30)),
        'halb vier',
      );
      expect(he.numberWordsConverter(1), 'אחת');
      expect(he.numberWordsConverter(3000), 'שלושת אלפים');
      expect(
        he.timeWordsConverter(const TimeValue(hour: 3, minute: 30)),
        'שלוש וחצי',
      );
    },
  );
}
