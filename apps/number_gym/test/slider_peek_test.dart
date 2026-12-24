import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:number_gym/features/training/ui/widgets/slider_peek.dart';
import 'package:number_gym/features/training/ui/widgets/reward_media_index.dart';

void main() {
  test('side reward clock positions match their specified screen edge', () {
    expect(
      sliderPeekPlacementForClockPosition(3).alignment,
      Alignment.centerRight,
    );
    expect(
      sliderPeekPlacementForClockPosition(9).hiddenOffset,
      const Offset(-1, 0),
    );
  });

  test('every session and consecutive day rotate reward artwork', () {
    const day = '2026-02-01';
    final first = rewardMediaIndex(day, 1, 8);
    expect(rewardMediaIndex('2026-02-02', 1, 8), (first + 1) % 8);
    expect(rewardMediaIndex(day, 2, 8), (first + 1) % 8);
    expect(rewardMediaIndex(day, 9, 8), first);
  });

  test('successive side milestones rotate without immediate repeats', () {
    const day = '2026-02-01';
    for (final ordinal in [1, 2, 3, 6, 7, 8]) {
      expect(
        rewardMediaIndex(day, ordinal, 3),
        isNot(rewardMediaIndex(day, ordinal + 1, 3)),
      );
    }
  });
}
