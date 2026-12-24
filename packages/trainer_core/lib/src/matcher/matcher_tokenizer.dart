import 'package:flutter/foundation.dart';

@immutable
class MatchingToken {
  const MatchingToken({
    required this.display,
    required this.normalized,
    this.numberValue,
    this.operatorKey,
  });

  final String display;
  final String normalized;
  final int? numberValue;
  final String? operatorKey;
}

abstract class MatcherTokenizer {
  List<MatchingToken> tokenize(String text);
}

// Evaluates content-specific speech units, without owning accumulated state.
// Indices refer to the displayed prompt segments; each occurrence is used once.
typedef RecognitionSegmentMatcher =
    List<int> Function(String recognizedText, List<bool> alreadyMatched);
