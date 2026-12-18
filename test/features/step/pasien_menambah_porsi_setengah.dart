import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: pasien menambah porsi setengah
Future<void> pasienMenambahPorsiSetengah(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.add_circle_outline));
  await tester.pumpAndSettle();
  expect(find.text('1.5×'), findsOneWidget);
}
