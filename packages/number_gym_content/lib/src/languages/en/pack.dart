import 'package:flutter/widgets.dart';
import 'package:trainer_core/trainer_core.dart';

import '../../domain/time_value.dart';
import '../language_pack.dart';
import '../normalization.dart';
import '../number_lexicon.dart';
import '../time_lexicon.dart';

LanguagePack buildEnglishPack() {
  return LanguagePack(
    language: LearningLanguage.english,
    code: 'en',
    label: 'English',
    locale: 'en-US',
    textDirection: TextDirection.ltr,
    numberWordsConverter: _numberToEnglish,
    numberWordsVariants: _englishNumberVariants,
    timeWordsConverter: _timeToEnglish,
    numberLexicon: _englishLexicon,
    timeLexicon: _englishTimeLexicon,
    operatorWords: _englishOperatorWords,
    ignoredWords: _englishIgnoredWords,
    ttsPreviewText: 'Hi! I’m your new voice. How do I sound?',
    preferredSpeechLocaleId: 'en_US',
    normalizer: normalizeLatin,
  );
}

String _numberToEnglish(int value) {
  if (value < 0) {
    throw RangeError('Negative numbers not supported');
  }
  if (value < 20) {
    const small = <String>[
      'zero',
      'one',
      'two',
      'three',
      'four',
      'five',
      'six',
      'seven',
      'eight',
      'nine',
      'ten',
      'eleven',
      'twelve',
      'thirteen',
      'fourteen',
      'fifteen',
      'sixteen',
      'seventeen',
      'eighteen',
      'nineteen',
    ];
    return small[value];
  }
  if (value < 100) {
    const tens = <int, String>{
      20: 'twenty',
      30: 'thirty',
      40: 'forty',
      50: 'fifty',
      60: 'sixty',
      70: 'seventy',
      80: 'eighty',
      90: 'ninety',
    };
    final tensValue = (value ~/ 10) * 10;
    final ones = value % 10;
    return ones == 0
        ? tens[tensValue]!
        : '${tens[tensValue]}-${_numberToEnglish(ones)}';
  }
  if (value < 1000) {
    final hundreds = value ~/ 100;
    final remainder = value % 100;
    return remainder == 0
        ? '${_numberToEnglish(hundreds)} hundred'
        : '${_numberToEnglish(hundreds)} hundred and ${_numberToEnglish(remainder)}';
  }
  if (value < 1000000) {
    final thousands = value ~/ 1000;
    final remainder = value % 1000;
    return remainder == 0
        ? '${_numberToEnglish(thousands)} thousand'
        : '${_numberToEnglish(thousands)} thousand ${_numberToEnglish(remainder)}';
  }
  if (value == 1000000) return 'one million';

  return value.toString();
}

String _timeToEnglish(TimeValue time) {
  final hour = time.hour;
  final minute = time.minute;
  if (hour == 0 && minute == 0) return 'midnight';
  if (hour == 12 && minute == 0) return 'noon';
  final clockHour = hour % 12 == 0 ? 12 : hour % 12;
  final words = _numberToEnglish(clockHour);
  final period = hour >= 12 ? ' p.m.' : ' a.m.';
  if (minute == 0) {
    final part = hour < 12
        ? 'morning'
        : hour < 18
        ? 'afternoon'
        : 'evening';
    return "$words o'clock in the $part";
  }
  if (minute == 15 || minute == 30) {
    final part = minute == 15 ? 'quarter past' : 'half past';
    if (hour == 0) return '$part midnight';
    if (hour == 12) return '$part noon';
    return '$part $words${hour >= 18
        ? ' in the evening'
        : hour >= 12
        ? ' in the afternoon'
        : ''}';
  }
  if (minute == 45) {
    final next = (hour + 1) % 24;
    if (next == 0) return 'quarter to midnight';
    if (next == 12) return 'quarter to noon';
    final nextWords = _numberToEnglish(next % 12);
    return 'quarter to $nextWords${next >= 18
        ? ' in the evening'
        : next >= 12
        ? ' in the afternoon'
        : ''}';
  }
  final minutes = _numberToEnglish(minute);
  return '$words ${minute < 10 ? 'oh ' : ''}$minutes$period';
}

Iterable<String> _englishNumberVariants(int value) sync* {
  final words = _numberToEnglish(value);
  if (words.startsWith('one hundred') || words.startsWith('one thousand')) {
    yield words.replaceFirst('one ', 'a ');
  }
  if (value == 0) yield 'oh';
  if (value >= 1000 && value % 1000 > 0 && value % 1000 < 100) {
    yield words.replaceFirst('thousand ', 'thousand and ');
  }
}

const _englishLexicon = NumberLexicon(
  units: {
    'zero': 0,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
  },
  tens: {
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
  },
  scales: {'hundred': 100, 'thousand': 1000, 'million': 1000000},
  conjunctions: {'and'},
);

const _englishTimeLexicon = TimeLexicon(
  quarterWords: {'quarter'},
  halfWords: {'half'},
  pastWords: {'past'},
  toWords: {'to'},
  oclockWords: {'clock', 'oclock'},
  connectorWords: {'and'},
  fillerWords: {'a', 'the', 'o'},
  specialTimeWords: {'midnight', 'noon', 'midday'},
);

const _englishOperatorWords = {
  'plus': 'PLUS',
  'add': 'PLUS',
  'added': 'PLUS',
  'sum': 'PLUS',
  'minus': 'MINUS',
  'subtract': 'MINUS',
  'subtracted': 'MINUS',
  'times': 'MULTIPLY',
  'multiply': 'MULTIPLY',
  'multiplied': 'MULTIPLY',
  'divide': 'DIVIDE',
  'divided': 'DIVIDE',
  'over': 'DIVIDE',
  'equal': 'EQUALS',
  'equals': 'EQUALS',
  'is': 'EQUALS',
  'x': 'MULTIPLY',
};

const _englishIgnoredWords = {'um', 'uh', 'erm', 'ah', 'eh', 'please'};
