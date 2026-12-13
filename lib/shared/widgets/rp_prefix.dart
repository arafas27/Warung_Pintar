import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Awalan "Rp" yang selalu terlihat di kolom nominal
/// (prefixText bawaan hanya muncul saat kolom difokus).
class RpPrefix extends StatelessWidget {
  const RpPrefix({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 18, right: 8),
      child: Text(
        'Rp',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
