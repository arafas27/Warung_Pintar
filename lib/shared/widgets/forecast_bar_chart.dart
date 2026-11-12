import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Grafik batang 7 hari untuk prediksi.
/// Digambar manual supaya tidak perlu paket fl_chart dulu.
class ForecastBarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final double chartHeight;

  const ForecastBarChart({
    super.key,
    required this.values,
    required this.labels,
    this.chartHeight = 96,
  });

  @override
  Widget build(BuildContext context) {
    final int maxValue = values.fold<int>(1, (int a, int b) => a > b ? a : b);
    final int highlight = values.indexOf(maxValue);

    return Column(
      children: <Widget>[
        SizedBox(
          height: chartHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              for (int i = 0; i < values.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: ((values[i] / maxValue) * chartHeight).clamp(10.0, chartHeight),
                        decoration: BoxDecoration(
                          color: i == highlight ? AppColors.primary : AppColors.greenSoft3,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                            bottom: Radius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            for (int i = 0; i < labels.length; i++)
              Expanded(
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: AppText.caption,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
