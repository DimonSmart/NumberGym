class SessionLifecycleTracker {
  DateTime? _startedAt;
  int _cardsCompleted = 0;
  bool _statsPersisted = false;

  DateTime? get startedAt => _startedAt;
  int get cardsCompleted => _cardsCompleted;
  bool get hasCompletedCards => _cardsCompleted > 0;
  bool get statsPersisted => _statsPersisted;

  void reset({DateTime? now}) {
    _startedAt = now ?? DateTime.now();
    _cardsCompleted = 0;
    _statsPersisted = false;
  }

  void incrementCompleted() {
    _cardsCompleted += 1;
  }

  Duration elapsed({DateTime? now}) {
    final startedAt = _startedAt;
    if (startedAt == null) {
      return Duration.zero;
    }
    final diff = (now ?? DateTime.now()).difference(startedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  void markStatsPersisted() {
    _statsPersisted = true;
  }
}
