import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: postingan dibuat {<menit>} menit yang lalu
Future<void> postinganDibuatMenitYangLalu(WidgetTester tester, dynamic param1) async {
  Konteks.waktu = DateTime.now().subtract(Duration(minutes: (param1 as num).toInt()));
}
