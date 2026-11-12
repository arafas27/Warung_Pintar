import 'package:flutter/material.dart';

import '../shared/widgets/app_shell.dart';
import 'theme.dart';

class WarungPandaiApp extends StatelessWidget {
  const WarungPandaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WarungPandai',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
