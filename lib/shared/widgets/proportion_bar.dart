import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Bar proporsi horizontal untuk 3 kelas sentimen.
class ProportionBar extends StatelessWidget {
  final List<int> values;
  final double height;
  final double gap;

  const ProportionBar({
    super.key,
    required this.values,
    this.height = 8,
    this.gap = 4,
  });

  @override
  Widget build(BuildContext context) {
    final int total = values.fold<int>(0, (int a, int b) => a + b);
    const List<Color> colors = <Color>[
      AppColors.mint,
      AppColors.amber,
      AppColors.coral,
    ];

    // Segmen bernilai 0 dilewati (Expanded dengan flex 0 membuat seluruh bar hilang).
    final List<int> shown = <int>[
      for (int i = 0; i < values.length; i++)
        if (total == 0 || values[i] > 0) i,
    ];

    return SizedBox(
      height: height,
      child: Row(
        // stretch: tinggi segmen harus ketat (kotak tanpa isi kalau tidak jadi 0).
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int k = 0; k < shown.length; k++) ...<Widget>[
            if (k > 0) SizedBox(width: gap),
            Expanded(
              flex: total == 0 ? 1 : values[shown[k]],
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: total == 0
                      ? AppColors.surfaceRaised
                      : colors[shown[k] % colors.length],
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris skor: label — bar — persen.
class ScoreBar extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const ScoreBar({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          SizedBox(width: 62, child: Text(label, style: AppText.label)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: AppColors.surfaceRaised,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value%',
              textAlign: TextAlign.right,
              style: AppText.labelStrong,
            ),
          ),
        ],
      ),
    );
  }
}
