import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Bintang 1–5 (terisi/kosong). Bintang rendah (≤2) berwarna merah.
class StarRow extends StatelessWidget {
  final int stars;
  final double size;

  const StarRow({super.key, required this.stars, this.size = 14});

  @override
  Widget build(BuildContext context) {
    final Color on = stars <= 2 ? AppColors.coral : AppColors.amber;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 1; i <= 5; i++)
          Icon(
            i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i <= stars ? on : AppColors.textFaint,
          ),
      ],
    );
  }
}
