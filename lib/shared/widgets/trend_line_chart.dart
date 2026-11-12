import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Grafik garis sederhana dengan gradasi di bawahnya.
/// Digambar manual supaya tidak perlu paket fl_chart dulu.
class TrendLineChart extends StatelessWidget {
  final List<int> values;
  final double height;

  const TrendLineChart({super.key, required this.values, this.height = 96});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _TrendPainter(values)),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values);

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    int maxValue = values.first;
    int minValue = values.first;
    for (final int v in values) {
      if (v > maxValue) maxValue = v;
      if (v < minValue) minValue = v;
    }

    final double span = (maxValue - minValue) == 0 ? 1 : (maxValue - minValue).toDouble();
    const double topPad = 6;
    const double bottomPad = 6;
    final double usable = size.height - topPad - bottomPad;
    final double dx = size.width / (values.length - 1);

    final Path line = Path();
    final Path area = Path();

    for (int i = 0; i < values.length; i++) {
      final double x = i * dx;
      final double y = topPad + usable - ((values[i] - minValue) / span) * usable;

      if (i == 0) {
        line.moveTo(x, y);
        area.moveTo(x, size.height);
        area.lineTo(x, y);
      } else {
        line.lineTo(x, y);
        area.lineTo(x, y);
      }
    }

    area.lineTo(size.width, size.height);
    area.close();

    final Paint fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.primary.withAlpha(46),
          AppColors.primary.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.primary;

    canvas.drawPath(area, fill);
    canvas.drawPath(line, stroke);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) => oldDelegate.values != values;
}
