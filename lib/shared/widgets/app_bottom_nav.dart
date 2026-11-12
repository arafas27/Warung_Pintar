import 'package:flutter/material.dart';

import '../../app/theme.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem(this.icon, this.activeIcon, this.label);
}

/// Bottom navigation mengikuti desain: ikon + label, warna hijau saat aktif.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    _NavItem(Icons.add_circle_outline, Icons.add_circle, 'Input'),
    _NavItem(Icons.chat_bubble_outline, Icons.chat_bubble, 'Sentimen'),
    _NavItem(Icons.history_outlined, Icons.history, 'Riwayat'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.neutralSoft)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          i == currentIndex ? _items[i].activeIcon : _items[i].icon,
                          size: 22,
                          color: i == currentIndex ? AppColors.primary : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _items[i].label,
                          style: i == currentIndex ? AppText.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ) : AppText.caption,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
