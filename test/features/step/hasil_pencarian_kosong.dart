import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: hasil pencarian kosong
Future<void> hasilPencarianKosong(WidgetTester tester) async {
  expect(Konteks.hasilCari, isEmpty);
}
