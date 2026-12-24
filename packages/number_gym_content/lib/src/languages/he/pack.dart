import 'package:flutter/widgets.dart';
import 'package:trainer_core/trainer_core.dart';

import '../../domain/time_value.dart';
import '../language_pack.dart';
import '../normalization.dart';
import '../number_lexicon.dart';
import '../time_lexicon.dart';

LanguagePack buildHebrewPack() {
  return LanguagePack(
    language: LearningLanguage.hebrew,
    code: 'he',
    label: 'Hebrew',
    locale: 'he-IL',
    textDirection: TextDirection.rtl,
    numberWordsConverter: _numberToHebrew,
    numberWordsVariants: _hebrewNumberVariants,
    timeWordsConverter: _timeToHebrew,
    numberLexicon: _hebrewLexicon,
    timeLexicon: _hebrewTimeLexicon,
    operatorWords: _hebrewOperatorWords,
    ignoredWords: _hebrewIgnoredWords,
    ttsPreviewText: 'היי! אני הקול החדש שלך. איך אני נשמע?',
    preferredSpeechLocaleId: 'he_IL',
    normalizer: normalizeHebrew,
  );
}

String _numberToHebrew(int value, {bool masculine = false}) {
  if (value < 0) throw RangeError('Negative numbers not supported');
  if (value < 20) {
    const feminine = [
      'אפס',
      'אחת',
      'שתיים',
      'שלוש',
      'ארבע',
      'חמש',
      'שש',
      'שבע',
      'שמונה',
      'תשע',
      'עשר',
      'אחת עשרה',
      'שתים עשרה',
      'שלוש עשרה',
      'ארבע עשרה',
      'חמש עשרה',
      'שש עשרה',
      'שבע עשרה',
      'שמונה עשרה',
      'תשע עשרה',
    ];
    const masculineWords = [
      'אפס',
      'אחד',
      'שניים',
      'שלושה',
      'ארבעה',
      'חמישה',
      'שישה',
      'שבעה',
      'שמונה',
      'תשעה',
      'עשרה',
      'אחד עשר',
      'שנים עשר',
      'שלושה עשר',
      'ארבעה עשר',
      'חמישה עשר',
      'שישה עשר',
      'שבעה עשר',
      'שמונה עשר',
      'תשעה עשר',
    ];
    return (masculine ? masculineWords : feminine)[value];
  }
  if (value < 100) {
    const tens = [
      '',
      '',
      'עשרים',
      'שלושים',
      'ארבעים',
      'חמישים',
      'שישים',
      'שבעים',
      'שמונים',
      'תשעים',
    ];
    final prefix = tens[value ~/ 10];
    final remainder = value % 10;
    return remainder == 0
        ? prefix
        : '$prefix ו${_numberToHebrew(remainder, masculine: masculine)}';
  }
  String append(String prefix, int remainder) {
    if (remainder == 0) return prefix;
    final conjunction =
        remainder < 20 || remainder % 10 == 0 && remainder < 100;
    return '$prefix ${conjunction ? 'ו' : ''}${_numberToHebrew(remainder, masculine: masculine)}';
  }

  if (value < 1000) {
    const hundreds = [
      '',
      'מאה',
      'מאתיים',
      'שלוש מאות',
      'ארבע מאות',
      'חמש מאות',
      'שש מאות',
      'שבע מאות',
      'שמונה מאות',
      'תשע מאות',
    ];
    return append(hundreds[value ~/ 100], value % 100);
  }
  if (value < 1000000) {
    const thousands = [
      '',
      'אלף',
      'אלפיים',
      'שלושת אלפים',
      'ארבעת אלפים',
      'חמשת אלפים',
      'ששת אלפים',
      'שבעת אלפים',
      'שמונת אלפים',
      'תשעת אלפים',
      'עשרת אלפים',
    ];
    final count = value ~/ 1000;
    final prefix = count <= 10
        ? thousands[count]
        : '${_numberToHebrew(count, masculine: true)} אלף';
    return append(prefix, value % 1000);
  }
  if (value == 1000000) return 'מיליון';
  return value.toString();
}

Iterable<String> _hebrewNumberVariants(int value) sync* {
  yield _numberToHebrew(value, masculine: true);
  final words = _numberToHebrew(value);
  yield words.replaceAll('שתים עשרה', 'שתיים עשרה');
  yield words.replaceAll('שתיים', 'שתים');
}

const _hebrewQuarter = 'רבע';
const _hebrewHalf = 'חצי';
const _hebrewPast = 'אחרי';
const _hebrewTo = 'לפני';

String _timeToHebrew(TimeValue time) {
  final hour = time.hour;
  final minute = time.minute;
  if (hour == 0 && minute == 0) return 'חצות';
  if (hour == 12 && minute == 0) return 'צהריים';
  final words = hour == 0 ? 'חצות' : _numberToHebrew(hour);
  if (minute == 0) return words;
  if (minute == 15) return '$words ורבע';
  if (minute == 30) return '$words וחצי';
  if (minute == 45 && hour == 23) return 'רבע לפני חצות';
  if (minute == 45 && hour < 12) return 'רבע ל${_numberToHebrew(hour + 1)}';
  if (minute < 10 && hour >= 13) return '$words אפס ${_numberToHebrew(minute)}';
  return '$words ו${_numberToHebrew(minute)}';
}

const _hebrewLexicon = NumberLexicon(
  units: {
    'אפס': 0,
    'אחד': 1,
    'אחת': 1,
    'שניים': 2,
    'שתיים': 2,
    'שנים': 2,
    'שלוש': 3,
    'שלושה': 3,
    'ארבע': 4,
    'ארבעה': 4,
    'חמש': 5,
    'חמישה': 5,
    'שש': 6,
    'שישה': 6,
    'שבע': 7,
    'שבעה': 7,
    'שמונה': 8,
    'תשע': 9,
    'תשעה': 9,
    'עשר': 10,
    'עשרה': 10,
    'מאתיים': 200,
    'אלפיים': 2000,
  },
  tens: {
    'עשרים': 20,
    'שלושים': 30,
    'ארבעים': 40,
    'חמישים': 50,
    'שישים': 60,
    'שבעים': 70,
    'שמונים': 80,
    'תשעים': 90,
  },
  scales: {
    'מאה': 100,
    'אלף': 1000,
    'אלפים': 1000,
    'מיליון': 1000000,
    'מיליונים': 1000000,
  },
  conjunctions: {'ו'},
);

const _hebrewTimeLexicon = TimeLexicon(
  quarterWords: {_hebrewQuarter},
  halfWords: {_hebrewHalf},
  pastWords: {_hebrewPast},
  toWords: {_hebrewTo},
  oclockWords: {},
  connectorWords: {},
  fillerWords: {},
  specialTimeWords: {'חצות', 'צהריים'},
);

const _hebrewOperatorWords = {
  'פלוס': 'PLUS',
  'מינוס': 'MINUS',
  'כפול': 'MULTIPLY',
  'חלקי': 'DIVIDE',
  'שווה': 'EQUALS',
  'זה': 'EQUALS',
  'x': 'MULTIPLY',
};

const _hebrewIgnoredWords = {'בבקשה'};
