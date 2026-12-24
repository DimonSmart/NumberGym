import 'package:trainer_core/trainer_core.dart';

import 'domain/time_value.dart';
import 'languages/language_pack.dart';
import 'number_gym_matcher_tokenizer.dart';
import 'time_speech_forms.dart';

/// Content-specific matching; the shared AnswerMatcher still owns preview,
/// confirmed highlights, timer completion and correction attempts.
class NumberGymSpeechMatcher {
  NumberGymSpeechMatcher(this.pack);
  final LanguagePack pack;
  late final NumberGymMatcherTokenizer _tokenizer = NumberGymMatcherTokenizer(
    pack,
  );

  RecognitionSegmentMatcher number(int expected) => (text, matched) {
    if (matched.first || !_matchesNumber(text, expected)) return const [];
    return const [0];
  };

  bool _matchesNumber(String text, int expected) {
    final cleaned = text.trim().replaceFirst(RegExp(r'[.!?]+$'), '');
    if (cleaned.isEmpty || RegExp(r'^[-−+]\s*').hasMatch(cleaned)) return false;
    final separator = switch (pack.code) {
      'es' || 'de' => r'[.\s\u00A0\u202F]',
      'fr' => r'[\s\u00A0\u202F]',
      _ => r'[,\s\u00A0\u202F]',
    };
    if (RegExp('^[0-9]{1,3}(?:$separator[0-9]{3})+\$').hasMatch(cleaned)) {
      return int.tryParse(cleaned.replaceAll(RegExp(r'[^0-9]'), '')) ==
          expected;
    }
    // A decimal separator is not an invitation to accept just its first part.
    if (RegExp(r'[0-9][.,][0-9]').hasMatch(cleaned)) return false;
    final tokens = _tokenizer.tokenize(cleaned);
    return tokens.isNotEmpty &&
        tokens.every((token) => token.numberValue == expected);
  }

  RecognitionSegmentMatcher time(TimeValue expected) {
    Set<String>? signatures;
    return (text, matched) {
      if (matched.first || RegExp(r'^\s*[-−]').hasMatch(text)) return const [];
      signatures ??= timeSpeechForms(
        pack,
        expected,
      ).map(_timeSignature).toSet();
      final signature = _timeSignature(text);
      return signature.isNotEmpty && signatures!.contains(signature)
          ? const [0]
          : const [];
    };
  }

  String _timeSignature(String text) {
    final normalized = pack
        .normalizer(text)
        .replaceAll(RegExp(r'\ba m\b'), 'am')
        .replaceAll(RegExp(r'\bp m\b'), 'pm')
        .replaceAll(RegExp(r'\bo clock\b'), 'oclock')
        .replaceAll(RegExp(r'\bit s\b'), 'its');
    return _tokenizer
        .tokenize(normalized)
        .map((token) {
          if (token.numberValue != null) return 'n:${token.numberValue}';
          if (token.operatorKey != null) return 'op:${token.operatorKey}';
          return 'w:${token.normalized}';
        })
        .join('|');
  }

  RecognitionSegmentMatcher phone(
    List<String> groups, {
    required bool includePrefix,
    required String countryCode,
  }) {
    return (text, matched) {
      final offset = includePrefix ? 1 : 0;
      final initial = [
        for (var i = 0; i < groups.length; i++) matched[i + offset],
      ];
      var initialMask = 0;
      for (var i = 0; i < initial.length; i++) {
        if (initial[i]) initialMask |= 1 << i;
      }

      // A hyphen is a telephone separator, not subtraction.
      final separatedText = text.replaceAll(RegExp(r'[-‐‑–—]'), ' ');
      final tokens = <MatchingToken>[];
      for (final part in separatedText.split(RegExp(r'[•,;]'))) {
        tokens.addAll(_tokenizer.tokenize(part));
      }
      final runs = <List<String>>[];
      var run = <String>[];
      var explicitPrefix = false;
      void flush() {
        if (run.isNotEmpty) runs.add(run);
        run = [];
      }

      for (final token in tokens) {
        if (token.operatorKey == 'PLUS' && runs.isEmpty && run.isEmpty) {
          explicitPrefix = true;
        } else if (token.numberValue != null) {
          final digits = RegExp(r'^[0-9]+$').hasMatch(token.display)
              ? token.display
              : token.numberValue.toString();
          run.add(digits);
        } else {
          flush();
        }
      }
      flush();
      if (runs.isEmpty) return const [];
      bool prefixMatched = includePrefix && matched.first;
      final localLength = groups.fold(0, (sum, group) => sum + group.length);
      final first = runs.first;
      final allFirst = first.join();
      // The prefix may arrive attached to the local number, or as separate digits.
      final hasCountryDigits =
          allFirst.length == localLength + countryCode.length;
      var wrongExplicitPrefix = false;
      if (explicitPrefix || hasCountryDigits) {
        if (allFirst.startsWith(countryCode)) {
          prefixMatched = true;
        } else {
          wrongExplicitPrefix = true;
        }
        var remove = countryCode.length;
        while (remove > 0 && first.isNotEmpty) {
          if (first.first.length <= remove) {
            remove -= first.removeAt(0).length;
          } else {
            first[0] = first.first.substring(remove);
            remove = 0;
          }
        }
      } else if (includePrefix &&
          runs.length == 1 &&
          allFirst == countryCode &&
          !groups.contains(countryCode)) {
        prefixMatched = true;
        first.clear();
      }

      var used = 0;
      for (final chunks in runs) {
        if (chunks.isEmpty) continue;
        used = _PhoneGroups(groups, initialMask).match(chunks, used);
      }
      // A second reading of ambiguous spoken numerals uses all possible
      // phrase boundaries, not only the greedy tokenizer. Choose one
      // interpretation, never merge evidence from the same words twice.
      if (!wrongExplicitPrefix &&
          (initialMask | used) != (1 << groups.length) - 1) {
        final readings = _tokenizer.digitReadings(separatedText);
        var starts = <int>[0];
        if (explicitPrefix || hasCountryDigits) {
          final firstReading = readings.indexWhere((r) => r.isNotEmpty);
          starts = firstReading < 0
              ? []
              : _PhoneGroups.consumeDigits(readings, firstReading, countryCode);
        }
        final match = _PhoneGroups(groups, initialMask);
        for (final start in starts) {
          used = match.better(used, match.matchReadings(readings, start));
        }
      }
      final totalMask = (1 << groups.length) - 1;
      final combined = initialMask | used;
      // Preserve the existing optional country-code behavior. Explicitly
      // incorrect country codes do not satisfy a displayed prefix.
      if (combined == totalMask && !wrongExplicitPrefix && used != 0) {
        prefixMatched = true;
      }
      return [
        if (includePrefix && prefixMatched && !matched.first) 0,
        for (var i = 0; i < groups.length; i++)
          if ((used & (1 << i)) != 0 && !initial[i]) i + offset,
      ];
    };
  }
}

/// Each candidate consumes its entire recognized span. Joining STT chunks and
/// partitioning a compact digit run are allowed; digits cannot be reused.
class _PhoneGroups {
  const _PhoneGroups(this.groups, this.confirmed);
  final List<String> groups;
  final int confirmed;

  int better(int a, int b) {
    final ac = _count(a & ~confirmed);
    final bc = _count(b & ~confirmed);
    return bc > ac || bc == ac && b < a ? b : a;
  }

  /// Match the exact digits of one or more groups using alternate number
  /// readings. Memoization keeps the work bounded by the short phone prompt.
  static List<int> consumeDigits(
    List<List<({String digits, int next})>> readings,
    int start,
    String target,
  ) {
    final memo = <(int, int), Set<int>>{};
    Set<int> visit(int index, int offset) {
      if (offset == target.length) return {index};
      if (index >= readings.length) return {};
      final key = (index, offset);
      return memo.putIfAbsent(
        key,
        () => {
          for (final reading in readings[index])
            if (target.startsWith(reading.digits, offset))
              ...visit(reading.next, offset + reading.digits.length),
        },
      );
    }

    return visit(start, 0).toList();
  }

  int matchReadings(
    List<List<({String digits, int next})>> readings,
    int start, {
    int used = 0,
  }) {
    final targets = <(String, int)>{};
    void collect(String digits, int bits) {
      if (bits != 0) targets.add((digits, bits));
      for (var i = 0; i < groups.length; i++) {
        final bit = 1 << i;
        if ((bits & bit) == 0) collect(digits + groups[i], bits | bit);
      }
    }

    collect('', 0);
    final memo = <(int, int), int>{};
    final consumed = <(int, String), List<int>>{};
    int visit(int index, int used) {
      if (index >= readings.length) return used;
      return memo.putIfAbsent((index, used), () {
        var best = visit(index + 1, used);
        for (final (digits, bits) in targets) {
          if ((used & bits) != 0) continue;
          final ends = consumed.putIfAbsent((
            index,
            digits,
          ), () => consumeDigits(readings, index, digits));
          for (final end in ends) {
            best = better(best, visit(end, used | bits));
          }
        }
        return best;
      });
    }

    return visit(start, used);
  }

  int match(List<String> chunks, int used) {
    final full = chunks.join();
    final length = groups.fold(0, (sum, group) => sum + group.length);
    final readings = [
      for (var i = 0; i < chunks.length; i++)
        [(digits: chunks[i], next: i + 1)],
    ];
    var result = matchReadings(readings, 0, used: used);
    // A compact full-length number can have a misrecognized group. Its
    // displayed boundaries still identify the remaining correct groups.
    if (full.length == length) {
      var cursor = 0;
      var aligned = used;
      for (var i = 0; i < groups.length; i++) {
        final group = groups[i];
        if (full.substring(cursor, cursor + group.length) == group) {
          aligned |= 1 << i;
        }
        cursor += group.length;
      }
      result = better(result, aligned);
    } else {
      final longest = groups
          .map((group) => group.length)
          .reduce((a, b) => a > b ? a : b);
      if ((full.length - length).abs() <= longest && full.length > longest) {
        var aligned = used;
        var left = 0;
        var right = full.length;
        var first = 0;
        var last = groups.length - 1;
        while (first <= last && full.startsWith(groups[first], left)) {
          aligned |= 1 << first;
          left += groups[first++].length;
        }
        while (last >= first &&
            right - groups[last].length >= left &&
            full.substring(right - groups[last].length, right) ==
                groups[last]) {
          aligned |= 1 << last;
          right -= groups[last--].length;
        }
        result = better(result, aligned);
      }
    }
    return result;
  }

  static int _count(int mask) {
    var count = 0;
    while (mask != 0) {
      mask &= mask - 1;
      count++;
    }
    return count;
  }
}
