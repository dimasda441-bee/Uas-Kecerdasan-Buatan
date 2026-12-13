import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const SentimenApp());
}

class SentimenApp extends StatelessWidget {
  const SentimenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Analisis Sentimen AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
