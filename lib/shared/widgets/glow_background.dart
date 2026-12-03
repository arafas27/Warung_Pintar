import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Latar gelap dengan dua cahaya lembut (mint di kanan atas,
/// ungu di kiri bawah) — ciri khas arah desain "Malam".
class GlowBackground extends StatelessWidget {
  final Widget child;

  const GlowBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: Stack(
        children: <Widget>[
          const Positioned(
            top: -180,
            right: -160,
            child: _Glow(size: 420, color: AppColors.mint, alpha: 0x52),
          ),
          const Positioned(
            bottom: 40,
            left: -200,
            child: _Glow(size: 360, color: AppColors.violet, alpha: 0x40),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  final int alpha;

  const _Glow({required this.size, required this.color, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color.withAlpha(alpha), color.withAlpha(0)],
            stops: const <double>[0, 0.68],
          ),
        ),
      ),
    );
  }
}
