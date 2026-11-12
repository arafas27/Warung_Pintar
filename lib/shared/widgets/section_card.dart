import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Kartu putih standar dengan sudut membulat dan garis tepi tipis.
class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Widget body = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? AppColors.neutralSoft,
          width: 1,
        ),
      ),
      child: child,
    );

    if (onTap == null) return body;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: body,
    );
  }
}
