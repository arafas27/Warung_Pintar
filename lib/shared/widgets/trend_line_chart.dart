import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Grafik garis bergradasi mint, dengan penanda titik tertinggi
/// dan titik terakhir. Opsional: label sumbu-x & label nilai puncak.
/// Digambar manual supaya tidak perlu paket fl_chart.
class TrendLineChart extends StatelessWidget {
  final List<int> values;
  final List<String>? labels;
  final String? peakLabel;
  final double height;

  const TrendLineChart({
    super.key,
    required this.values,
    this.labels,
    this.peakLabel,
    this.height = 110,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: _TrendPainter(values, peakLabel)),
        ),
        if (labels != null) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (final String l in labels!)
                Expanded(
                  child: Text(
                    l,
                    textAlign: TextAlign.center,
                    style: AppText.caption,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.peakLabel);

  final List<int> values;
  final String? peakLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final int maxValue = values.reduce(math.max);
    // Sumbu bawah minimal 60% dari puncak, supaya selisih kecil tidak tampak dramatis.
    final int minValue = math.min(
      values.reduce(math.min),
      (maxValue * 0.6).round(),
    );
    final double span = (maxValue - minValue) == 0
        ? 1
        : (maxValue - minValue).toDouble();
    final double topPad = peakLabel != null ? 26 : 10;
    const double bottomPad = 8;
    final double usable = size.height - topPad - bottomPad;

    // Titik dipusatkan per kolom supaya sejajar dengan label.
    final double col = size.width / values.length;
    final List<Offset> pts = <Offset>[
      for (int i = 0; i < values.length; i++)
        Offset(
          col * i + col / 2,
          topPad + usable - ((values[i] - minValue) / span) * usable,
        ),
    ];

    // Garis bantu putus-putus
    final Paint grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (int g = 0; g < 3; g++) {
      final double y = topPad + usable * g / 2;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), grid);
      }
    }

    final Path line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      final Offset a = pts[i - 1];
      final Offset b = pts[i];
      final double cx = (a.dx + b.dx) / 2;
      line.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
    }

    final Path area = Path.from(line)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.mint.withAlpha(0x5A),
            AppColors.mint.withAlpha(0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.mintLight,
    );

    final Offset peak = pts[values.indexOf(maxValue)];
    canvas.drawCircle(
      peak,
      7,
      Paint()..color = AppColors.mintLight.withAlpha(0x40),
    );
    canvas.drawCircle(peak, 4.5, Paint()..color = AppColors.bg);
    canvas.drawCircle(
      peak,
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = AppColors.mintLight,
    );

    if (peakLabel != null) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: peakLabel,
          style: const TextStyle(
            fontFamily: kFontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final double x = (peak.dx - tp.width / 2).clamp(
        0.0,
        size.width - tp.width,
      );
      tp.paint(canvas, Offset(x, peak.dy - tp.height - 10));
    }

    if (pts.last != peak) {
      canvas.drawCircle(pts.last, 3.5, Paint()..color = AppColors.mintLight);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.peakLabel != peakLabel;
}
