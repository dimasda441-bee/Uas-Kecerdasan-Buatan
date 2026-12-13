import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const SentimenApp());
}

class SentimenApp extends StatelessWidget {
  const SentimenApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Monokrom: warna hanya dipakai di hasil analisis (dan pesan error).
    final scheme = ColorScheme.fromSeed(
      seedColor: Colors.black,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    ).copyWith(surface: Colors.white);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    return MaterialApp(
      title: 'Analisis Sentimen AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          scrolledUnderElevation: 0,
          // AppBar transparan: paksa ikon status bar tetap gelap.
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          titleTextStyle: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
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
