import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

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
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1015),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5A5F),
          brightness: Brightness.dark,
          surface: const Color(0xFF171A21),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
