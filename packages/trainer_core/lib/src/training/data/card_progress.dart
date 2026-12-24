import 'dart:math' as math;

import 'package:hive/hive.dart';

class CardCluster {
  final int lastAnswerAt;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;

  const CardCluster({
    required this.lastAnswerAt,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
  });

  int get totalAttempts => correctCount + wrongCount + skippedCount;

  double get accuracy {
    final total = totalAttempts;
    if (total == 0) return 0;
    return correctCount / total;
  }

  CardCluster copyWith({
    int? lastAnswerAt,
    int? correctCount,
    int? wrongCount,
    int? skippedCount,
  }) {
    return CardCluster(
      lastAnswerAt: lastAnswerAt ?? this.lastAnswerAt,
      correctCount: correctCount ?? this.correctCount,
      wrongCount: wrongCount ?? this.wrongCount,
      skippedCount: skippedCount ?? this.skippedCount,
    );
  }
}

class CardProgress {
  final bool learned;
  final List<CardCluster> clusters;
  final int learnedAt;
  final int firstAttemptAt;
  final int consecutiveCorrect;

  // Null fields are legacy aggregate-only records. Preserve their known totals
  // without fabricating the order of mixed clusters.
  final int? lifetimeCorrect;
  final int? lifetimeWrong;
  final int? lifetimeSkipped;
  final List<bool>? recentOutcomes;

  const CardProgress({
    required this.learned,
    required this.clusters,
    required this.learnedAt,
    required this.firstAttemptAt,
    this.consecutiveCorrect = 0,
    this.lifetimeCorrect,
    this.lifetimeWrong,
    this.lifetimeSkipped,
    this.recentOutcomes,
  });

  int get answeredAttempts => totalCorrect + totalWrong;
  int get totalAttempts => answeredAttempts + totalSkipped;
  int get totalCorrect =>
      lifetimeCorrect ??
      clusters.fold(0, (sum, cluster) => sum + cluster.correctCount);
  int get totalSkipped =>
      lifetimeSkipped ??
      clusters.fold(0, (sum, cluster) => sum + cluster.skippedCount);
  int get totalWrong =>
      lifetimeWrong ??
      clusters.fold(0, (sum, cluster) => sum + cluster.wrongCount);

  CardCluster? get lastCluster => clusters.isEmpty ? null : clusters.last;

  List<bool> knownRecentOutcomes(int limit) {
    if (limit <= 0) return const [];
    final recorded = recentOutcomes;
    if (recorded != null) {
      return recorded.skip(math.max(0, recorded.length - limit)).toList();
    }

    // Only an unambiguous trailing sequence can be recovered from old data.
    final backwards = <bool>[];
    for (final cluster in clusters.reversed) {
      if (cluster.totalAttempts == 0) continue;
      if (cluster.correctCount != 0 &&
          cluster.correctCount != cluster.totalAttempts)
        break;
      final count = math.min(limit - backwards.length, cluster.totalAttempts);
      backwards.addAll(List.filled(count, cluster.correctCount > 0));
      if (backwards.length == limit) break;
    }
    if (consecutiveCorrect > backwards.length) {
      return List.filled(math.min(limit, consecutiveCorrect), true);
    }
    return backwards.reversed.toList();
  }

  double recentAccuracy({required int windowAttempts}) {
    final required = math.min(windowAttempts, totalAttempts);
    if (required <= 0) return 0;
    final outcomes = knownRecentOutcomes(required);
    // Unknown legacy evidence is not a successful attempt.
    return outcomes.where((correct) => correct).length / required;
  }

  bool hasKnownRecentAccuracy(int windowAttempts) {
    final required = math.min(windowAttempts, totalAttempts);
    return required > 0 && knownRecentOutcomes(required).length == required;
  }

  CardProgress copyWith({
    bool? learned,
    List<CardCluster>? clusters,
    int? learnedAt,
    int? firstAttemptAt,
    int? consecutiveCorrect,
    int? lifetimeCorrect,
    int? lifetimeWrong,
    int? lifetimeSkipped,
    List<bool>? recentOutcomes,
  }) {
    return CardProgress(
      learned: learned ?? this.learned,
      clusters: clusters ?? this.clusters,
      learnedAt: learnedAt ?? this.learnedAt,
      firstAttemptAt: firstAttemptAt ?? this.firstAttemptAt,
      consecutiveCorrect: consecutiveCorrect ?? this.consecutiveCorrect,
      lifetimeCorrect: lifetimeCorrect ?? this.lifetimeCorrect,
      lifetimeWrong: lifetimeWrong ?? this.lifetimeWrong,
      lifetimeSkipped: lifetimeSkipped ?? this.lifetimeSkipped,
      recentOutcomes: recentOutcomes ?? this.recentOutcomes,
    );
  }

  static const CardProgress empty = CardProgress(
    learned: false,
    clusters: <CardCluster>[],
    learnedAt: 0,
    firstAttemptAt: 0,
    consecutiveCorrect: 0,
  );
}

class CardProgressAdapter extends TypeAdapter<CardProgress> {
  @override
  final int typeId = 0;

  @override
  CardProgress read(BinaryReader reader) {
    final learned = reader.readBool();
    final learnedAt = reader.readInt();
    final firstAttemptAt = reader.readInt();
    final clusterCount = reader.readInt();
    final clusters = <CardCluster>[];
    for (var i = 0; i < clusterCount; i += 1) {
      final lastAnswerAt = reader.readInt();
      final correctCount = reader.readInt();
      final wrongCount = reader.readInt();
      final skippedCount = reader.readInt();
      clusters.add(
        CardCluster(
          lastAnswerAt: lastAnswerAt,
          correctCount: correctCount,
          wrongCount: wrongCount,
          skippedCount: skippedCount,
        ),
      );
    }
    final consecutiveCorrect = reader.availableBytes > 0 ? reader.readInt() : 0;
    final hasExactData = reader.availableBytes > 0;
    final lifetimeCorrect = hasExactData ? reader.readInt() : null;
    final lifetimeWrong = hasExactData ? reader.readInt() : null;
    final lifetimeSkipped = hasExactData ? reader.readInt() : null;
    final recent = hasExactData
        ? List<bool>.generate(reader.readInt(), (_) => reader.readBool())
        : null;
    return CardProgress(
      learned: learned,
      clusters: clusters,
      learnedAt: learnedAt,
      firstAttemptAt: firstAttemptAt,
      consecutiveCorrect: consecutiveCorrect < 0 ? 0 : consecutiveCorrect,
      lifetimeCorrect: lifetimeCorrect,
      lifetimeWrong: lifetimeWrong,
      lifetimeSkipped: lifetimeSkipped,
      recentOutcomes: recent,
    );
  }

  @override
  void write(BinaryWriter writer, CardProgress obj) {
    writer.writeBool(obj.learned);
    writer.writeInt(obj.learnedAt);
    writer.writeInt(obj.firstAttemptAt);
    writer.writeInt(obj.clusters.length);
    for (final cluster in obj.clusters) {
      writer.writeInt(cluster.lastAnswerAt);
      writer.writeInt(cluster.correctCount);
      writer.writeInt(cluster.wrongCount);
      writer.writeInt(cluster.skippedCount);
    }
    writer.writeInt(obj.consecutiveCorrect);
    writer.writeInt(obj.totalCorrect);
    writer.writeInt(obj.totalWrong);
    writer.writeInt(obj.totalSkipped);
    final recent = obj.recentOutcomes ?? obj.knownRecentOutcomes(10);
    writer.writeInt(recent.length);
    for (final correct in recent) {
      writer.writeBool(correct);
    }
  }
}
