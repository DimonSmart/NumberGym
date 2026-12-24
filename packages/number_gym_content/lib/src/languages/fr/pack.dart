import 'package:flutter/widgets.dart';
import 'package:trainer_core/trainer_core.dart';

import '../../domain/time_value.dart';
import '../language_pack.dart';
import '../normalization.dart';
import '../number_lexicon.dart';
import '../time_lexicon.dart';

LanguagePack buildFrenchPack() {
  return LanguagePack(
    language: LearningLanguage.french,
    code: 'fr',
    label: 'French',
    locale: 'fr-FR',
    textDirection: TextDirection.ltr,
    numberWordsConverter: _numberToFrench,
    numberWordsVariants: _frenchNumberVariants,
    timeWordsConverter: _timeToFrench,
    numberLexicon: _frenchLexicon,
    timeLexicon: _frenchTimeLexicon,
    operatorWords: _frenchOperatorWords,
    ignoredWords: _frenchIgnoredWords,
    ttsPreviewText: 'Salut ! Je suis ta nouvelle voix. Ça te va ?',
    preferredSpeechLocaleId: 'fr_FR',
    normalizer: normalizeLatin,
  );
}

String _numberToFrench(int value) {
  if (value < 0) {
    throw RangeError('Negative numbers not supported');
  }
  if (value < 17) {
    const small = <String>[
      'zéro',
      'un',
      'deux',
      'trois',
      'quatre',
      'cinq',
      'six',
      'sept',
      'huit',
      'neuf',
      'dix',
      'onze',
      'douze',
      'treize',
      'quatorze',
      'quinze',
      'seize',
    ];
    return small[value];
  }
  if (value < 20) {
    return 'dix-${_numberToFrench(value - 10)}';
  }
  if (value < 70) {
    const tens = <int, String>{
      20: 'vingt',
      30: 'trente',
      40: 'quarante',
      50: 'cinquante',
      60: 'soixante',
    };
    final tensValue = (value ~/ 10) * 10;
    final ones = value % 10;
    if (ones == 0) return tens[tensValue]!;
    if (ones == 1) return '${tens[tensValue]} et un';
    return '${tens[tensValue]}-${_numberToFrench(ones)}';
  }
  if (value < 80) {
    final remainder = value - 60;
    if (remainder == 11) return 'soixante et onze';
    return 'soixante-${_numberToFrench(remainder)}';
  }
  if (value < 100) {
    final remainder = value - 80;
    if (remainder == 0) return 'quatre-vingts';
    if (remainder == 1) return 'quatre-vingt-un';
    return 'quatre-vingt-${_numberToFrench(remainder)}';
  }
  if (value < 1000) {
    final hundreds = value ~/ 100;
    final remainder = value % 100;
    final prefix = hundreds == 1 ? 'cent' : '${_numberToFrench(hundreds)} cent';
    return remainder == 0
        ? (hundreds == 1 ? prefix : '${prefix}s')
        : '$prefix ${_numberToFrench(remainder)}';
  }
  if (value < 1000000) {
    final thousands = value ~/ 1000;
    final remainder = value % 1000;
    final prefix = thousands == 1
        ? 'mille'
        : '${_numberToFrench(thousands).replaceFirst(RegExp(r'cents$'), 'cent').replaceFirst(RegExp(r'vingts$'), 'vingt')} mille';
    return remainder == 0 ? prefix : '$prefix ${_numberToFrench(remainder)}';
  }
  if (value == 1000000) return 'un million';

  return value.toString();
}

String _frenchHour(int hour) {
  if (hour == 0) return 'minuit';
  if (hour == 12) return 'midi';
  if (hour == 1) return 'une heure';
  if (hour == 21) return 'vingt et une heures';
  return '${_numberToFrench(hour)} heures';
}

String _frenchMinutes(int minute) {
  final words = _numberToFrench(minute);
  return words.endsWith('un') ? '${words}e' : words;
}

String _timeToFrench(TimeValue time) {
  final hour = time.hour;
  final minute = time.minute;
  final words = _frenchHour(hour);
  if (minute == 0) return words;
  if (minute == 45 && hour == 23) return 'minuit moins le quart';
  if (hour > 12 || minute == 45 && (hour == 0 || hour == 12)) {
    return '$words ${_frenchMinutes(minute)}';
  }
  if (minute == 15) return '$words et quart';
  if (minute == 30) {
    return '$words et ${hour == 0 || hour == 12 ? 'demi' : 'demie'}';
  }
  if (minute == 45) return '${_frenchHour((hour + 1) % 24)} moins le quart';
  return '$words ${_frenchMinutes(minute)}';
}

Iterable<String> _frenchNumberVariants(int value) sync* {
  final words = _numberToFrench(value);
  // STT may omit silent plural marks, or use the feminine numeral.
  if (words.endsWith('cents') || words.endsWith('vingts')) {
    yield words.substring(0, words.length - 1);
  }
  if (words.endsWith('un')) yield '${words}e';
}

const _frenchLexicon = NumberLexicon(
  units: {
    'zero': 0,
    'un': 1,
    'une': 1,
    'deux': 2,
    'trois': 3,
    'quatre': 4,
    'cinq': 5,
    'six': 6,
    'sept': 7,
    'huit': 8,
    'neuf': 9,
    'dix': 10,
    'onze': 11,
    'douze': 12,
    'treize': 13,
    'quatorze': 14,
    'quinze': 15,
    'seize': 16,
  },
  tens: {
    'vingt': 20,
    'vingts': 20,
    'trente': 30,
    'quarante': 40,
    'cinquante': 50,
    'soixante': 60,
  },
  scales: {'cent': 100, 'mille': 1000, 'million': 1000000, 'millions': 1000000},
  conjunctions: {'et'},
);

const _frenchTimeLexicon = TimeLexicon(
  quarterWords: {'quart'},
  halfWords: {'demie', 'demi'},
  pastWords: {'apres'},
  toWords: {'moins'},
  oclockWords: {'heure', 'heures'},
  connectorWords: {'et'},
  fillerWords: {'le', 'la', 'les'},
  specialTimeWords: {'minuit', 'midi'},
);

const _frenchOperatorWords = {
  'plus': 'PLUS',
  'moins': 'MINUS',
  'fois': 'MULTIPLY',
  'multiplie': 'MULTIPLY',
  'divise': 'DIVIDE',
  'egal': 'EQUALS',
  'est': 'EQUALS',
  'x': 'MULTIPLY',
};

const _frenchIgnoredWords = {'svp'};
