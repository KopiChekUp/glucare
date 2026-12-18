import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: hasil pencarian berisi {'Nasi putih'}
Future<void> hasilPencarianBerisi(WidgetTester tester, String param1) async {
  expect(Konteks.hasilCari.map((i) => i.name), contains(param1));
}
