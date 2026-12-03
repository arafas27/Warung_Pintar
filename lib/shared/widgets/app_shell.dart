import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/sales_input/sales_input_screen.dart';
import '../../features/sentiment/sentiment_screen.dart';
import 'app_bottom_nav.dart';
import 'glow_background.dart';

/// Kerangka aplikasi: 4 tab + bottom navigation.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = AppTab.dashboard;

  @override
  void initState() {
    super.initState();
    _index = AppTab.index.value;
    AppTab.index.addListener(_handleTabChange);
  }

  @override
  void dispose() {
    AppTab.index.removeListener(_handleTabChange);
    super.dispose();
  }

  void _handleTabChange() {
    if (!mounted) return;
    setState(() => _index = AppTab.index.value);
  }

  @override
  Widget build(BuildContext context) {
    return GlowBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: const <Widget>[
            DashboardScreen(),
            SalesInputScreen(),
            SentimentScreen(),
            HistoryScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _index,
          onTap: (int i) => AppTab.go(i),
        ),
      ),
    );
  }
}
