import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Badge kecil untuk label sentimen (Positif / Netral / Negatif).
class SentimentPill extends StatelessWidget {
  final String label;
  final bool compact;

  const SentimentPill({super.key, required this.label, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final Color fg = AppColors.sentimentColor(label);
    final Color bg = AppColors.sentimentBg(label);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
