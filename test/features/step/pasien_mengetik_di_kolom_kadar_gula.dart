import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: pasien mengetik {'180'} di kolom kadar gula
Future<void> pasienMengetikDiKolomKadarGula(WidgetTester tester, String param1) async {
  // kolom kadar gula adalah TextField pertama di halaman
  await tester.enterText(find.byType(TextField).first, param1);
  await tester.pump();
}
