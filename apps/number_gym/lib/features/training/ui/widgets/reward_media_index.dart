/// Selects cyclic presentation art from a local calendar day and a 1-based
/// ordinal. Calendar arithmetic is independent of daylight saving offsets.
int rewardMediaIndex(String dayKey, int ordinal, int assetCount) {
  assert(assetCount > 0);
  final day = DateTime.parse(dayKey);
  final dayOrdinal = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(1970)).inDays;
  return (dayOrdinal + ordinal - 1) % assetCount;
}
