import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/horizon_theme.dart';

void main() {
  runApp(const NoEscapeeApp());
}

class NoEscapeeApp extends StatelessWidget {
  const NoEscapeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoEscapee',
      debugShowCheckedModeBanner: false,
      theme: buildHorizonTheme(),
      home: const HomeScreen(),
    );
  }
}
