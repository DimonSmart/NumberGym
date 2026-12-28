import 'five_mascot.dart';
import 'package:flutter/material.dart';

const Duration sliderPeekMoveDuration = Duration(milliseconds: 500);
const Duration sliderPeekHoldDuration = Duration(milliseconds: 500);

class SliderPeekPlacement {
  const SliderPeekPlacement({
    required this.alignment,
    required this.hiddenOffset,
  });

  final Alignment alignment;
  final Offset hiddenOffset;
}

SliderPeekPlacement sliderPeekPlacementForClockPosition(int clockPosition) {
  switch (clockPosition) {
    case 0:
      return const SliderPeekPlacement(
        alignment: Alignment(0.0, -1.0),
        hiddenOffset: Offset(0.0, -1.0),
      );
    case 1:
      return const SliderPeekPlacement(
        alignment: Alignment(0.7, -1.0),
        hiddenOffset: Offset(0.0, -1.0),
      );
    case 2:
      return const SliderPeekPlacement(
        alignment: Alignment(1.0, -0.7),
        hiddenOffset: Offset(1.0, 0.0),
      );
    case 3:
      return const SliderPeekPlacement(
        alignment: Alignment(1.0, 0.0),
        hiddenOffset: Offset(1.0, 0.0),
      );
    case 4:
      return const SliderPeekPlacement(
        alignment: Alignment(1.0, 0.7),
        hiddenOffset: Offset(1.0, 0.0),
      );
    case 5:
      return const SliderPeekPlacement(
        alignment: Alignment(0.7, 1.0),
        hiddenOffset: Offset(0.0, 1.0),
      );
    case 6:
      return const SliderPeekPlacement(
        alignment: Alignment(0.0, 1.0),
        hiddenOffset: Offset(0.0, 1.0),
      );
    case 7:
      return const SliderPeekPlacement(
        alignment: Alignment(-0.7, 1.0),
        hiddenOffset: Offset(0.0, 1.0),
      );
    case 8:
      return const SliderPeekPlacement(
        alignment: Alignment(-1.0, 0.7),
        hiddenOffset: Offset(-1.0, 0.0),
      );
    case 9:
      return const SliderPeekPlacement(
        alignment: Alignment(-1.0, 0.0),
        hiddenOffset: Offset(-1.0, 0.0),
      );
    case 10:
      return const SliderPeekPlacement(
        alignment: Alignment(-1.0, -0.7),
        hiddenOffset: Offset(-1.0, 0.0),
      );
    case 11:
      return const SliderPeekPlacement(
        alignment: Alignment(-0.7, -1.0),
        hiddenOffset: Offset(0.0, -1.0),
      );
    default:
      return const SliderPeekPlacement(
        alignment: Alignment(0.0, -1.0),
        hiddenOffset: Offset(0.0, -1.0),
      );
  }
}

Animation<Offset> createSliderPeekAnimation({
  required AnimationController controller,
  required int clockPosition,
}) {
  final placement = sliderPeekPlacementForClockPosition(clockPosition);
  return Tween<Offset>(
    begin: placement.hiddenOffset,
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOut));
}

Future<void> playSliderPeekSequence({
  required AnimationController controller,
  Duration holdDuration = sliderPeekHoldDuration,
  bool Function()? shouldContinue,
}) async {
  try {
    await controller.forward(from: 0);
    if (shouldContinue != null && !shouldContinue()) return;
    await Future<void>.delayed(holdDuration);
    if (shouldContinue != null && !shouldContinue()) return;
    await controller.reverse();
  } on TickerCanceled {
    // Controller was disposed while the sequence was running.
  }
}

Size resolveSliderPeekSize(BuildContext context) {
  final screen = MediaQuery.sizeOf(context);
  return Size(screen.width * 0.24, screen.height * 0.35);
}

class SliderPeekOverlay extends StatelessWidget {
  const SliderPeekOverlay({
    super.key,
    required this.action,
    required this.clockPosition,
    required this.animation,
  });

  final FiveAction action;
  final int clockPosition;
  final Animation<Offset> animation;

  @override
  Widget build(BuildContext context) {
    final placement = sliderPeekPlacementForClockPosition(clockPosition);
    final sliderSize = resolveSliderPeekSize(context);
    return IgnorePointer(
      child: Align(
        alignment: placement.alignment,
        child: SizedBox(
          width: sliderSize.width,
          height: sliderSize.height,
          child: SlideTransition(
            position: MediaQuery.disableAnimationsOf(context)
                ? const AlwaysStoppedAnimation(Offset.zero)
                : animation,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FiveMascot(action),
            ),
          ),
        ),
      ),
    );
  }
}
