import 'package:flutter/material.dart';

import '../features/auth/onboarding_screen.dart';
import '../shared/widgets/app_shell.dart';
import 'shop_state.dart';
import 'theme.dart';

class WarungPandaiApp extends StatelessWidget {
  const WarungPandaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WarungPandai',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: ListenableBuilder(
        listenable: ShopState.instance,
        builder: (BuildContext context, _) {
          return ShopState.instance.isLoggedIn
              ? const AppShell()
              : const OnboardingScreen();
        },
      ),
    );
  }
}
