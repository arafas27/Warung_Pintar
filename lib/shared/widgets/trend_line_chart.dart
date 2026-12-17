import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Grafik garis bergradasi mint, dengan penanda titik tertinggi
/// dan titik terakhir. Opsional: label sumbu-x & label nilai puncak.
/// Digambar manual supaya tidak perlu paket fl_chart.
class TrendLineChart extends StatefulWidget {
  final List<int> values;
  final List<String>? labels;
  final String? peakLabel;
  final double height;

  /// Teks tooltip per titik (mis. "Sen, 12 Jan · Rp 450 rb"). Bila diisi,
  /// grafik bisa disentuh/digeser untuk melihat nilai tiap hari.
  final List<String>? pointLabels;

  const TrendLineChart({
    super.key,
    required this.values,
    this.labels,
    this.peakLabel,
    this.height = 110,
    this.pointLabels,
  });

  @override
  State<TrendLineChart> createState() => _TrendLineChartState();
}

class _TrendLineChartState extends State<TrendLineChart> {
  int? _selected;

  bool get _interactive =>
      widget.pointLabels != null &&
      widget.pointLabels!.length == widget.values.length;

  void _pick(double dx, double width) {
    if (!_interactive || widget.values.isEmpty) return;
    final int i = (dx / (width / widget.values.length)).floor().clamp(
      0,
      widget.values.length - 1,
    );
    if (i != _selected) setState(() => _selected = i);
  }

  @override
  void didUpdateWidget(covariant TrendLineChart old) {
    super.didUpdateWidget(old);
    if (_selected != null && _selected! >= widget.values.length) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int? sel = _interactive ? _selected : null;
    return Column(
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (TapDownDetails d) =>
                  _pick(d.localPosition.dx, c.maxWidth),
              onHorizontalDragStart: (DragStartDetails d) =>
                  _pick(d.localPosition.dx, c.maxWidth),
              onHorizontalDragUpdate: (DragUpdateDetails d) =>
                  _pick(d.localPosition.dx, c.maxWidth),
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _TrendPainter(
                    widget.values,
                    widget.peakLabel,
                    selected: sel,
                    selectedLabel: sel == null
                        ? null
                        : widget.pointLabels![sel],
                  ),
                ),
              ),
            );
          },
        ),
        if (widget.labels != null) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (int i = 0; i < widget.labels!.length; i++)
                Expanded(
                  child: Text(
                    widget.labels![i],
                    textAlign: TextAlign.center,
                    style: sel == i
                        ? AppText.caption.copyWith(
                            color: AppColors.mintLight,
                            fontWeight: FontWeight.w700,
                          )
                        : AppText.caption,
                  ),
                ),
            ],
          ),
        ],
        if (_interactive && sel == null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            'Sentuh atau geser grafik untuk lihat nilai per hari',
            style: AppText.caption,
          ),
        ],
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(
    this.values,
    this.peakLabel, {
    this.selected,
    this.selectedLabel,
  });

  final List<int> values;
  final String? peakLabel;
  final int? selected;
  final String? selectedLabel;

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

    if (peakLabel != null && selected == null) {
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

    final int? sel = selected;
    if (sel != null && sel < pts.length) {
      final Offset p = pts[sel];
      canvas.drawLine(
        Offset(p.dx, topPad - 6),
        Offset(p.dx, size.height),
        Paint()
          ..color = AppColors.mintLight.withAlpha(0x70)
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        p,
        8,
        Paint()..color = AppColors.mintLight.withAlpha(0x40),
      );
      canvas.drawCircle(p, 5, Paint()..color = AppColors.bg);
      canvas.drawCircle(
        p,
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = AppColors.mintLight,
      );
      if (selectedLabel != null) {
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: selectedLabel,
            style: const TextStyle(
              fontFamily: kFontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        const double padX = 8, padY = 4;
        final double w = tp.width + padX * 2, h = tp.height + padY * 2;
        final double x = (p.dx - w / 2).clamp(0.0, size.width - w);
        final double y = (p.dy - h - 12).clamp(0.0, size.height - h);
        final RRect box = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(8),
        );
        canvas.drawRRect(box, Paint()..color = AppColors.bg);
        canvas.drawRRect(
          box,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = AppColors.mintLight.withAlpha(0x90),
        );
        tp.paint(canvas, Offset(x + padX, y + padY));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.peakLabel != peakLabel ||
      oldDelegate.selected != selected ||
      oldDelegate.selectedLabel != selectedLabel;
}
