import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const SentimenApp());
}

class SentimenApp extends StatelessWidget {
  const SentimenApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4B3FD6));
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );
    return MaterialApp(
      title: 'Analisis Sentimen AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.85),
          contentPadding: const EdgeInsets.all(18),
          border: border(scheme.outlineVariant),
          enabledBorder: border(scheme.outlineVariant),
          focusedBorder: border(scheme.primary, 2),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

/// Untuk panel "Flutter Widget Preview" di VS Code.
@Preview(name: 'Beranda', size: Size(393, 852))
Widget previewBeranda() => const SentimenApp();
