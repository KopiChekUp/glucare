import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: semua hasil pencarian mengandung {'nasi'}
Future<void> semuaHasilPencarianMengandung(WidgetTester tester, String param1) async {
  for (final item in Konteks.hasilCari) {
    expect(item.name.toLowerCase(), contains(param1.toLowerCase()));
  }
}
