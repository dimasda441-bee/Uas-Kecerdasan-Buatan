import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentimen_app/main.dart';

void main() {
  testWidgets('App menampilkan input & tombol analisis', (WidgetTester tester) async {
    await tester.pumpWidget(const SentimenApp());

    expect(find.text('Analisis Sentimen AI'), findsOneWidget);
    expect(find.text('Analisis Sentimen'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
