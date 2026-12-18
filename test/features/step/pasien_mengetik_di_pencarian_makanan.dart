import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: pasien mengetik {'pisang'} di pencarian makanan
Future<void> pasienMengetikDiPencarianMakanan(WidgetTester tester, String param1) async {
  await tester.enterText(find.byType(TextField).first, param1);
  await tester.pumpAndSettle();
}
