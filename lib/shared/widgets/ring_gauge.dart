import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Cincin progres bergradasi (mint → ungu) dengan konten di tengah.
class RingGauge extends StatelessWidget {
  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget child;
  final Gradient gradient;

  const RingGauge({
    super.key,
    required this.value,
    required this.child,
    this.size = 200,
    this.stroke = 14,
    this.gradient = AppColors.ringGradient,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(value.clamp(0.0, 1.0), stroke, gradient),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.gradient);

  final double value;
  final double stroke;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Rect arcRect = rect.deflate(stroke / 2);

    canvas.drawArc(
      arcRect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.surfaceRaised,
    );

    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = gradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value || old.stroke != stroke;
}
