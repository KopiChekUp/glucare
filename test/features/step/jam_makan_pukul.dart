import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: jam makan pukul {<jam>}
Future<void> jamMakanPukul(WidgetTester tester, dynamic param1) async {
  Konteks.waktu = DateTime(2026, 12, 18, (param1 as num).toInt(), 0);
}
