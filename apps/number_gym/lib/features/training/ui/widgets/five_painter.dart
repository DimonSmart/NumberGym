part of 'five_mascot.dart';

class _FivePainter extends CustomPainter {
  _FivePainter(this.requested, this.clock) : super(repaint: clock);
  final FiveAction requested;
  late FiveAction action;
  final Animation<double> clock;
  static const ink = Color(0xff071b32),
      cream = Color(0xfffff6e5),
      orange = Color(0xffff8c00),
      gold = Color(0xffffbf12),
      navy = Color(0xff19335a);
  late Canvas c;
  bool isAction(FiveAction a) => action == a;
  void shape(Path path, Color color, {double width = 3, Color? bottom}) {
    final paint = Paint()..color = color;
    if (bottom != null) {
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color, bottom],
      ).createShader(path.getBounds());
    }
    c.drawPath(path, paint);
    if (width > 0) {
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = width
          ..color = ink,
      );
    }
  }

  void oval(
    double x,
    double y,
    double rx,
    double ry,
    Color color, [
    double width = 0,
  ]) => shape(
    Path()..addOval(
      Rect.fromCenter(center: Offset(x, y), width: 2 * rx, height: 2 * ry),
    ),
    color,
    width: width,
  );
  void line(Path p, double width, [Color color = ink]) => c.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color,
  );
  void limb(Path p) {
    line(p, 17);
    line(p, 12, navy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    final scale = size.shortestSide / 240;
    c.save();
    c.translate(
      (size.width - 240 * scale) / 2,
      (size.height - 240 * scale) / 2,
    );
    c.scale(scale);
    action = requested;
    var t = clock.value;
    if (requested == FiveAction.idle) {
      final ms = t * requested.duration.inMilliseconds;
      t = (ms % 3600) / 3600;
      for (final (start, gesture) in const [
        (2100, FiveAction.blink),
        (4400, FiveAction.lookAround),
        (8100, FiveAction.blink),
        (11800, FiveAction.adjustBand),
        (15100, FiveAction.blink),
      ]) {
        final progress = (ms - start) / gesture.duration.inMilliseconds;
        if (progress >= 0 && progress < 1) {
          action = gesture;
          t = progress;
          break;
        }
      }
    }
    final phase = math.pi * t;
    final pulse = math.sin(phase);
    final pose = Curves.easeOut.transform((t * 3).clamp(0, 1.0));
    final jump = isAction(FiveAction.skipRope)
        ? math.pow(math.sin(phase * 3), 2).toDouble()
        : 0.0;
    final nod = isAction(FiveAction.nod) || isAction(FiveAction.encourage);
    final dy =
        -jump * 15 +
        (nod
            ? pulse * 8
            : requested == FiveAction.idle
            ? 2 * math.sin(10 * math.pi * clock.value)
            : 0);
    oval(120, 219, 66 - jump * 12, 6, const Color(0x27071b32));
    if (isAction(FiveAction.skipRope) && math.cos(phase * 6) < 0) rope(phase);
    for (final s in [-1.0, 1.0]) {
      c.save();
      c.translate(120, 0);
      c.scale(s, 1);
      limb(
        Path()
          ..moveTo(24, 166 + dy)
          ..quadraticBezierTo(28 + jump * 10, 185 + dy, 30, 200 + dy * .8),
      );
      c.translate(0, -jump * 15);
      shape(
        Path()
          ..moveTo(15, 211)
          ..quadraticBezierTo(13, 187, 27, 188)
          ..quadraticBezierTo(41, 187, 42, 197)
          ..quadraticBezierTo(61, 198, 62, 211)
          ..close(),
        orange,
        bottom: const Color(0xffed5400),
      );
      oval(48, 207, 13, 7, cream, 2);
      shape(
        Path()..addRRect(
          RRect.fromLTRBR(13, 208, 64, 219, const Radius.circular(5)),
        ),
        cream,
      );
      line(
        Path()
          ..moveTo(26, 197)
          ..lineTo(36, 194),
        3,
        cream,
      );
      c.restore();
    }
    c.translate(0, dy);
    body();
    face(t, pulse);
    arms(pose, pulse, t);
    if (isAction(FiveAction.skipRope) && math.cos(phase * 6) >= 0) {
      c.translate(0, -dy);
      rope(phase);
    }
    c.restore();
  }

  void rope(double phase) {
    final y = 132 + 97 * math.cos(phase * 6);
    line(
      Path()
        ..moveTo(24, 132)
        ..cubicTo(0, y, 48, y, 120, y)
        ..cubicTo(192, y, 240, y, 216, 132),
      3,
      orange,
    );
  }

  void body() {
    final five = Path()
      ..moveTo(81, 22)
      ..quadraticBezierTo(126, 14, 177, 28)
      ..lineTo(168, 72)
      ..lineTo(152, 70)
      ..lineTo(151, 79)
      ..cubicTo(212, 95, 181, 201, 87, 172)
      ..quadraticBezierTo(68, 166, 60, 150)
      ..lineTo(81, 124)
      ..cubicTo(133, 157, 154, 103, 67, 103)
      ..close();
    shape(five.shift(const Offset(0, 8)), const Color(0xff0065b3), width: 4);
    shape(
      five,
      const Color(0xff67dcff),
      bottom: const Color(0xff1aaff5),
      width: 4,
    );
    line(
      Path()
        ..moveTo(83, 56)
        ..lineTo(72, 98)
        ..quadraticBezierTo(123, 97, 128, 119),
      3,
      const Color(0xffd7faff),
    );
    line(
      Path()
        ..moveTo(65, 150)
        ..quadraticBezierTo(111, 194, 163, 155),
      3,
      const Color(0xffafefff),
    );
    shape(
      Path()
        ..moveTo(74, 49)
        ..quadraticBezierTo(73, 31, 82, 29)
        ..quadraticBezierTo(127, 21, 177, 35)
        ..quadraticBezierTo(184, 38, 176, 60)
        ..quadraticBezierTo(126, 43, 74, 49),
      gold,
      bottom: orange,
      width: 4,
    );
    line(
      Path()
        ..moveTo(85, 33)
        ..quadraticBezierTo(122, 27, 163, 36),
      2,
      cream,
    );
  }

  void face(double t, double pulse) {
    final thinking = isAction(FiveAction.think);
    final down = isAction(FiveAction.showAnswer) || isAction(FiveAction.watch);
    for (final s in [-1.0, 1.0]) {
      final x = 117 + 15 * s;
      final blink =
          isAction(FiveAction.blink) || (s > 0 && isAction(FiveAction.wink));
      final closed = blink && pulse > .5;
      final brow = 54.0 + (thinking ? s * 4 * pulse : 0.0);
      line(
        Path()
          ..moveTo(x - 9, brow)
          ..quadraticBezierTo(x, brow - 8, x + 9, brow),
        4,
      );
      if (closed) {
        line(
          Path()
            ..moveTo(x - 10, 74)
            ..quadraticBezierTo(x, 60, x + 10, 74),
          4,
        );
        continue;
      }
      oval(x, 70, 12, 15, Colors.white, 1.8);
      final px =
          x -
          s * 2 +
          (isAction(FiveAction.lookAround) ? 4 * math.sin(2 * t * math.pi) : 0);
      final py =
          70.0 +
          (down
              ? 5
              : thinking
              ? -5
              : 0);
      oval(px, py, 7, 10, ink);
      oval(px - 2, py - 4, 2.4, 2.4, Colors.white);
    }
    if (isAction(FiveAction.watch)) {
      oval(120, 96, 6, 8, ink);
      oval(120, 100, 3, 2, const Color(0xffff6954));
    } else if (action.index <= FiveAction.nod.index ||
        thinking ||
        isAction(FiveAction.encourage)) {
      line(
        Path()
          ..moveTo(104, 91)
          ..quadraticBezierTo(119, thinking ? 96 : 105, 135, 90),
        4,
      );
    } else {
      shape(
        Path()
          ..moveTo(101, 90)
          ..quadraticBezierTo(119, 96, 142, 88)
          ..quadraticBezierTo(129, 125, 101, 90),
        ink,
        width: 1,
      );
      shape(
        Path()
          ..moveTo(106, 92)
          ..quadraticBezierTo(120, 96, 137, 91)
          ..quadraticBezierTo(122, 102, 106, 92),
        Colors.white,
        width: 0,
      );
      oval(125, 103, 7, 2.6, const Color(0xffff604b));
    }
  }

  void arms(double pose, double pulse, double t) {
    final liftY = 164 - 118 * Curves.easeInOut.transform(pulse);
    for (final s in [-1.0, 1.0]) {
      final right = s > 0;
      final raised = right || isAction(FiveAction.flex);
      final start = right ? const Offset(175, 126) : const Offset(81, 137);
      final rest = Offset(120 + 70 * s, 163);
      final target = switch (action) {
        FiveAction.flex => Offset(120 + 81 * s, 90),
        FiveAction.lift when right => Offset(207, liftY),
        FiveAction.lift => const Offset(46, 114),
        FiveAction.skipRope => Offset(120 + 96 * s, 132),
        FiveAction.watch => Offset(right ? 129 : 103, 144),
        FiveAction.adjustBand when right => const Offset(179, 43),
        FiveAction.think when right => const Offset(139, 113),
        FiveAction.showAnswer when right => const Offset(201, 176),
        FiveAction.fistPump when right => Offset(204, 105 - 28 * pulse),
        FiveAction.thumbsUp when right => const Offset(207, 106),
        FiveAction.encourage when right => const Offset(202, 118),
        FiveAction.wave when right => Offset(
          203 + 10 * math.sin(6 * math.pi * t),
          74,
        ),
        FiveAction.highFive when right => const Offset(201, 77),
        _ => rest,
      };
      final hand = Offset.lerp(rest, target, switch (action) {
        FiveAction.lift || FiveAction.skipRope => 1.0,
        FiveAction.adjustBand => pulse,
        _ => pose,
      })!;
      final elbow = Offset(
        (hand.dx + start.dx) / 2 + s * (isAction(FiveAction.flex) ? 16 : 9),
        math.max(start.dy, hand.dy) - 4,
      );
      limb(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(elbow.dx, elbow.dy, hand.dx, hand.dy),
      );
      c.save();
      c.translate(hand.dx, hand.dy);
      c.scale(s, 1);
      final open =
          right && (isAction(FiveAction.wave) || isAction(FiveAction.highFive));
      if (open) {
        c.rotate(
          isAction(FiveAction.wave) ? 0.32 * math.sin(6 * math.pi * t) : -.2,
        );
        c.scale(isAction(FiveAction.highFive) ? 1 + .48 * pulse : 1.0);
        for (var i = -2; i <= 2; i++) {
          final finger = Path()
            ..moveTo(i * 4, -3)
            ..lineTo(i * 7, -22 + i.abs() * 3);
          line(finger, 9);
          line(finger, 5, cream);
        }
      }
      if (right &&
          (isAction(FiveAction.thumbsUp) ||
              isAction(FiveAction.encourage) ||
              isAction(FiveAction.showAnswer))) {
        final point = isAction(FiveAction.showAnswer);
        final finger = Path()
          ..moveTo(-5, 0)
          ..lineTo(point ? 6 : -8, point ? 25 : -21);
        line(finger, 13);
        line(finger, 7, cream);
      }
      oval(0, 0, 12, 12, cream, 2.7);
      if (!open) {
        line(
          Path()
            ..moveTo(-9, -4)
            ..quadraticBezierTo(1, -8, 2, 2),
          1.8,
        );
        if (raised && target != rest) {
          line(
            Path()
              ..moveTo(3, 3)
              ..lineTo(10, 3),
            1.5,
          );
        }
      }
      c.restore();
    }
    if (isAction(FiveAction.watch)) {
      oval(141, 144, 11, 11, orange, 2);
      oval(141, 144, 8, 8, cream);
      line(
        Path()
          ..moveTo(141, 139)
          ..lineTo(141, 144)
          ..lineTo(145, 146),
        2,
      );
    }
    if (isAction(FiveAction.medal)) {
      c.save();
      c.translate(0, -20 * (1 - pose));
      line(
        Path()
          ..moveTo(91, 126)
          ..lineTo(120, 156)
          ..lineTo(152, 115),
        8,
        const Color(0xffdf4539),
      );
      oval(120, 157, 18, 18, gold, 3);
      oval(120, 157, 13, 13, orange, 1);
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final angle = math.pi * (i / 5 - .5);
        final radius = i.isEven ? 11 : 5;
        final x = 120 + radius * math.cos(angle);
        final y = 157 + radius * math.sin(angle);
        if (i == 0) {
          star.moveTo(x, y);
        } else {
          star.lineTo(x, y);
        }
      }
      shape(star..close(), cream, width: 0);
      c.restore();
    }
    if (isAction(FiveAction.lift)) {
      c.save();
      c.translate(87, liftY + 24);
      line(
        Path()
          ..moveTo(104, -5)
          ..quadraticBezierTo(101, -23, 109, -23)
          ..moveTo(131, -23)
          ..quadraticBezierTo(139, -23, 136, -5),
        6,
      );
      oval(120, 4, 23, 19, ink, 2);
      line(
        Path()
          ..moveTo(118, 5)
          ..lineTo(106, 5)
          ..lineTo(114, -5)
          ..lineTo(114, 12)
          ..moveTo(122, -3)
          ..quadraticBezierTo(134, -10, 132, 0)
          ..lineTo(122, 11)
          ..lineTo(134, 11),
        3,
        gold,
      );
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_FivePainter oldDelegate) =>
      oldDelegate.requested != requested || oldDelegate.clock != clock;
}
