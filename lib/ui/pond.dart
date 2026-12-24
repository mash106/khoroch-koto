import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Your budget drawn as a pond. A full pond is an untouched budget, and the
/// water goes down as you spend.
class Pond extends StatelessWidget {
  /// 1 is full, 0 is empty.
  final double level;

  const Pond({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: level.clamp(0.0, 1.0)),
        duration: still ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          size: const Size(double.infinity, 150),
          painter: _PondPainter(value, context.c),
        ),
      ),
    );
  }
}

class _PondPainter extends CustomPainter {
  final double level;
  final Palette c;

  _PondPainter(this.level, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    // Room is kept at the top for the lily, and a little water always stays.
    final top = size.height - 16 - level * (size.height - 66);

    _water(canvas, size, top, 5, 0.4, c.water.withValues(alpha: 0.45));
    _lily(canvas, Offset(size.width * 0.78, top + 9));
    _water(canvas, size, top + 11, 4, 2.6, c.water);
  }

  void _water(Canvas canvas, Size size, double y, double wave, double shift,
      Color color) {
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width + 4; x += 4) {
      path.lineTo(
        x,
        y + math.sin(x / size.width * math.pi * 3 + shift) * wave,
      );
    }
    path
      ..lineTo(size.width + 4, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _lily(Canvas canvas, Offset base) {
    canvas.drawOval(
      Rect.fromCenter(center: base.translate(-34, 2), width: 58, height: 11),
      Paint()..color = c.leaves[0],
    );
    canvas.drawOval(
      Rect.fromCenter(center: base.translate(26, 4), width: 40, height: 8),
      Paint()..color = c.leaves[0].withValues(alpha: 0.7),
    );

    // Outer petals first, so the middle ones sit in front.
    const petals = [
      (-1.15, 26.0, 0.55), (1.15, 26.0, 0.55),
      (-0.7, 31.0, 0.72), (0.7, 31.0, 0.72),
      (-0.3, 34.0, 0.88), (0.3, 34.0, 0.88),
      (0.0, 35.0, 1.0),
    ];
    for (final (angle, length, strength) in petals) {
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-length * 0.3, -length * 0.55, 0, -length)
        ..quadraticBezierTo(length * 0.3, -length * 0.55, 0, 0);
      canvas.drawPath(
        petal,
        Paint()..color = Color.lerp(c.page, c.lily, strength * 0.75)!,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PondPainter old) => old.level != level || old.c != c;
}

/// Spending per day, drawn as reeds growing out of the water line.
class Reeds extends StatelessWidget {
  /// One amount for each day of the month.
  final List<double> days;

  const Reeds({super.key, required this.days});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 120),
        painter: _ReedPainter(days, context.c),
      );
}

class _ReedPainter extends CustomPainter {
  final List<double> days;
  final Palette c;

  _ReedPainter(this.days, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    final most = days.fold(0.0, math.max);
    final step = size.width / days.length;
    final width = math.min(step * 0.5, 7.0);

    for (var i = 0; i < days.length; i++) {
      final x = step * (i + 0.5);
      if (days[i] <= 0 || most <= 0) {
        canvas.drawCircle(
          Offset(x, size.height - 4),
          1.5,
          Paint()..color = c.soft,
        );
        continue;
      }
      final height = math.max(days[i] / most * (size.height - 8), 6.0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x - width / 2, size.height - height, width, height),
          topLeft: Radius.circular(width),
        ),
        Paint()..color = days[i] == most ? c.lily : c.deep,
      );
    }
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = c.line
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ReedPainter old) => old.days != days || old.c != c;
}
