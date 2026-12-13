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
        horizontal: compact ? 9 : 12,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Titik warna sentimen.
class SentimentDot extends StatelessWidget {
  final Color color;
  final double size;

  const SentimentDot({super.key, required this.color, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(color: color.withAlpha(0x66), blurRadius: 6),
        ],
      ),
    );
  }
}
