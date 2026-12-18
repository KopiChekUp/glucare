import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:glucosee/screens/patient/self_glucose_input_page.dart';

/// Usage: halaman catat gula darah terbuka
Future<void> halamanCatatGulaDarahTerbuka(WidgetTester tester) async {
  await initializeDateFormatting('id_ID');
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: SelfGlucoseInputPage()));
  await tester.pumpAndSettle();
  expect(find.text('Catat Gula Darah'), findsOneWidget);
}
