import 'domain/time_value.dart';
import 'languages/language_pack.dart';

/// Equivalent renderings of one 24-hour time. The tokenizer equates number
/// words and digits after this language-specific grammar is generated.
Iterable<String> timeSpeechForms(LanguagePack pack, TimeValue time) sync* {
  final h = time.hour;
  final m = time.minute;
  final next = (h + 1) % 24;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final next12 = next % 12 == 0 ? 12 : next % 12;
  final words = pack.numberWordsConverter;
  final forms = <String>{
    time.displayText,
    pack.timeWordsConverter(time),
    '$h $m',
    if (m == 0) '$h',
  };

  void add(String form) => forms.add(form);
  void addAll(Iterable<String> items) => forms.addAll(items);

  switch (pack.code) {
    case 'en':
      if (m == 0) addAll(['$h oclock', '$h o clock']);
      if (m > 0 && m < 10) addAll(['$h oh $m', '$h zero $m']);
      final period = h < 12 ? 'am' : 'pm';
      final direct = m == 0 ? '$h12' : '$h12 $m';
      final dayparts = h < 12
          ? ['in the morning', if (h < 6) 'at night']
          : [
              if (h < 18) 'in the afternoon',
              if (h >= 17) 'in the evening',
              if (h >= 20) 'at night',
            ];
      for (final suffix in [period, ...dayparts]) {
        add('$direct $suffix');
        if (m == 0) add('$h12 oclock $suffix');
        if (m > 0 && m < 10) {
          addAll(['$h12 oh $m $suffix', '$h12 zero $m $suffix']);
        }
      }
      if (m > 0 && m <= 30) {
        add('$m past $h');
        if (m == 15) addAll(['quarter past $h', 'a quarter past $h']);
        if (m == 30) add('half past $h');
        for (final suffix in [period, ...dayparts]) {
          add('$m past $h12 $suffix');
          if (m == 15) {
            addAll([
              'quarter past $h12 $suffix',
              'a quarter past $h12 $suffix',
            ]);
          }
          if (m == 30) add('half past $h12 $suffix');
        }
      }
      if (m > 30) {
        add('${60 - m} to $next');
        if (m == 45) {
          final target = next == 0
              ? 'midnight'
              : next == 12
              ? 'noon'
              : '$next';
          addAll(['quarter to $target', 'a quarter to $target']);
        }
        final nextPeriod = next < 12 ? 'am' : 'pm';
        final nextDaypart = next < 12
            ? 'in the morning'
            : next < 18
            ? 'in the afternoon'
            : 'in the evening';
        for (final suffix in [nextPeriod, nextDaypart]) {
          add('${60 - m} to $next12 $suffix');
          if (m == 45) {
            addAll([
              'quarter to $next12 $suffix',
              'a quarter to $next12 $suffix',
            ]);
          }
        }
      }
      if (h == 0 || h == 12) {
        final name = h == 0 ? 'midnight' : 'noon';
        if (m == 0) add(h == 0 ? '12 midnight' : 'midday');
        if (m > 0) addAll(['$name $m', '$m past $name']);
        if (m == 15) addAll(['quarter past $name', 'a quarter past $name']);
        if (m == 30) add('half past $name');
      }
      addAll(forms.toList().map((f) => "it is $f"));
      addAll(
        forms
            .toList()
            .where((f) => !f.startsWith('it is '))
            .map((f) => "it's $f"),
      );
      break;
    case 'es':
      void direct(int hour, String suffix) {
        for (final prefix in ['', hour == 1 ? 'la ' : 'las ']) {
          final head = '$prefix$hour';
          if (m == 0) {
            addAll([
              '$head$suffix',
              '$head en punto$suffix',
              '$head horas$suffix',
            ]);
          }
          if (m > 0) {
            addAll([
              '$head y $m$suffix',
              '$head $m$suffix',
              '$head horas $m minutos$suffix',
            ]);
          }
          if (m == 15) add('$head y cuarto$suffix');
          if (m == 30) add('$head y media$suffix');
        }
      }
      direct(h, '');
      for (final suffix
          in h < 12
              ? [' de la mañana', if (h < 6) ' de la madrugada']
              : [if (h < 20) ' de la tarde', if (h >= 19) ' de la noche']) {
        direct(h12, suffix);
      }
      if (m > 30) {
        for (final prefix in ['', next == 1 ? 'la ' : 'las ']) {
          add('$prefix$next menos ${60 - m}');
          if (m == 45) add('$prefix$next menos cuarto');
        }
      }
      if (h == 0 || h == 12) {
        final name = h == 0 ? 'medianoche' : 'mediodía';
        if (m == 0) add(name);
        if (m > 0) add('$name y $m');
        if (m == 15) add('$name y cuarto');
        if (m == 30) add('$name y media');
      }
      addAll(forms.toList().expand((f) => ['es $f', 'son $f']));
      break;
    case 'fr':
      void direct(int hour, String suffix) {
        for (final label in ['heure', 'heures', 'h']) {
          final head = '$hour $label';
          if (m == 0) add('$head$suffix');
          if (m > 0) addAll(['$head $m$suffix', '$head $m minutes$suffix']);
          if (m == 15) add('$head et quart$suffix');
          if (m == 30) {
            addAll(['$head et demie$suffix', '$head et demi$suffix']);
          }
        }
      }
      direct(h, '');
      for (final suffix
          in h < 12
              ? [' du matin']
              : [if (h < 18) ' de l’après-midi', if (h >= 17) ' du soir']) {
        direct(h12, suffix);
      }
      if (m > 30) {
        for (final label in ['heure', 'heures']) {
          add('$next $label moins ${60 - m}');
          if (m == 45) add('$next $label moins le quart');
        }
      }
      if (h == 0 || h == 12) {
        final name = h == 0 ? 'minuit' : 'midi';
        if (m == 0) add(name);
        if (m > 0) add('$name $m');
        if (m == 15) add('$name et quart');
        if (m == 30) add('$name et demi');
      }
      addAll(forms.toList().map((f) => 'il est $f'));
      break;
    case 'de':
      void direct(int hour, String suffix) {
        if (m == 0) addAll(['$hour$suffix', '$hour Uhr$suffix']);
        if (m > 0) addAll(['$hour Uhr $m$suffix', '$hour $m$suffix']);
        if (m > 0 && m <= 30) add('$m nach $hour$suffix');
        if (m == 15) add('Viertel nach $hour$suffix');
        if (m == 30) add('halb ${hour == 23 ? 0 : hour + 1}$suffix');
        if (m > 30) {
          final target = hour == 23 ? 0 : hour + 1;
          add('${60 - m} vor $target$suffix');
          if (m == 45) add('Viertel vor $target$suffix');
        }
      }
      direct(h, '');
      for (final suffix
          in h < 12
              ? [' morgens', if (h < 6) ' nachts']
              : [
                  if (h < 18) ' nachmittags',
                  if (h >= 17) ' abends',
                  if (h >= 20) ' nachts',
                ]) {
        // Direct 12-hour forms; use the following 12-hour clock hour for half/to.
        if (m == 0) addAll(['$h12$suffix', '$h12 Uhr$suffix']);
        if (m > 0) addAll(['$h12 Uhr $m$suffix', '$h12 $m$suffix']);
        if (m == 15) add('Viertel nach $h12$suffix');
        if (m == 30) add('halb $next12$suffix');
        if (m == 45) add('Viertel vor $next12$suffix');
      }
      addAll(forms.toList().map((f) => 'es ist $f'));
      break;
    case 'he':
      if (m == 0) add('$h');
      if (m > 0) addAll(['$h ו$m', '$h ו${words(m)}']);
      if (m > 0 && m < 10) add('$h אפס $m');
      if (m == 15) addAll(['$h ורבע', 'רבע אחרי $h']);
      if (m == 30) addAll(['$h וחצי', 'חצי אחרי $h']);
      if (m == 45) {
        addAll(['רבע לפני $next', 'רבע ל$next', 'רבע ל${words(next)}']);
      }
      if (h == 0 || h == 12) {
        final name = h == 0 ? 'חצות' : 'צהריים';
        if (m == 0) add(h == 0 ? '12 בלילה' : '12 בצהריים');
        if (m > 0) addAll(['$name ו$m', '$name ו${words(m)}']);
      }
      final periods = h < 12
          ? ['בבוקר', if (h < 6) 'בלילה']
          : [
              if (h < 17) 'אחר הצהריים',
              if (h >= 17) 'בערב',
              if (h >= 21) 'בלילה',
            ];
      for (final period in periods) {
        if (m == 0) add('$h12 $period');
        if (m > 0) {
          addAll([
            '$h12 $m $period',
            '$h12 ו$m $period',
            '$h12 ו${words(m)} $period',
          ]);
        }
        if (m == 15) add('$h12 ורבע $period');
        if (m == 30) add('$h12 וחצי $period');
        if (m == 45) {
          addAll(['רבע לפני $next12 $period', 'רבע ל${words(next12)} $period']);
        }
      }
      addAll(forms.toList().expand((f) => ['השעה $f', 'בשעה $f']));
      break;
  }
  yield* forms;
}
