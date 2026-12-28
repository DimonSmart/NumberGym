import 'dart:math' as math;
import 'package:flutter/material.dart';

part 'five_painter.dart';

enum FiveAction {
  idle,
  blink,
  lookAround,
  adjustBand,
  nod,
  thumbsUp,
  wink,
  fistPump,
  think,
  encourage,
  showAnswer,
  watch,
  wave,
  flex,
  highFive,
  medal,
  skipRope,
  lift;

  Duration get duration => Duration(
    milliseconds: switch (this) {
      nod || wink => 240,
      thumbsUp || fistPump => 460,
      wave || flex => 1400,
      skipRope || lift => 2800,
      idle => 18000,
      blink => 260,
      _ => 1600,
    },
  );
}

/// Playback belongs to the view. It never advances an exercise or awards points.
class FiveMascot extends StatefulWidget {
  const FiveMascot(this.action, {super.key});
  final FiveAction action;
  @override
  State<FiveMascot> createState() => _FiveMascotState();
}

class _FiveMascotState extends State<FiveMascot>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this);
  bool? reduced;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final value = MediaQuery.disableAnimationsOf(context);
    if (value != reduced) {
      reduced = value;
      _play();
    }
  }

  @override
  void didUpdateWidget(FiveMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.action != widget.action) _play();
  }

  void _play() {
    _clock.stop();
    _clock.duration = widget.action.duration;
    if (reduced!) {
      _clock.value = widget.action == FiveAction.idle ? 0 : .5;
    } else if (widget.action == FiveAction.idle) {
      _clock.repeat();
    } else {
      _clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size.square(240),
      painter: _FivePainter(widget.action, _clock),
    ),
  );
}

class RewardWithFive extends StatelessWidget {
  const RewardWithFive({
    super.key,
    required this.action,
    required this.size,
    required this.art,
  });
  final FiveAction action;
  final double size;
  final Widget art;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: FractionallySizedBox(
            widthFactor: .8,
            heightFactor: .8,
            child: art,
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: SizedBox.square(
            dimension: size * .55,
            child: FiveMascot(action),
          ),
        ),
      ],
    ),
  );
}
