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
    this.height = 10,
    this.gap = 3,
  });

  @override
  Widget build(BuildContext context) {
    final int total = values.fold<int>(0, (int a, int b) => a + b);
    final List<Color> colors = <Color>[
      AppColors.primary,
      AppColors.warningAccent,
      AppColors.dangerAlt,
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Row(
          children: <Widget>[
            for (int i = 0; i < values.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                flex: total == 0 ? 1 : values[i],
                child: ColoredBox(color: colors[i % colors.length]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
