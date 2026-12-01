import 'package:flutter/material.dart';

import 'screens/menu_screen.dart';
import 'theme.dart';

void main() {
  runApp(const RedLobsterApp());
}

/// Root widget: sets the app title, theme and first screen.
class RedLobsterApp extends StatelessWidget {
  const RedLobsterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Red Lobster Orders',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const MenuScreen(),
    );
  }
}