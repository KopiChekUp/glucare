import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:glucosee/screens/patient/add_food_log_page.dart';

/// Usage: halaman catat makanan terbuka
Future<void> halamanCatatMakananTerbuka(WidgetTester tester) async {
  await initializeDateFormatting('id_ID');
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: AddFoodLogPage()));
  await tester.pumpAndSettle();
  expect(find.text('Catat Makanan'), findsOneWidget);
}
