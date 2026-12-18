import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: hasilnya file PDF yang valid
Future<void> hasilnyaFilePdfYangValid(WidgetTester tester) async {
  final pdf = Konteks.pdf;
  expect(pdf, isNotNull);
  expect(pdf!.length, greaterThan(1000));
  expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');
}
