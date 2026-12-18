import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: kadar gula darah {<kadar>} mg/dL
Future<void> kadarGulaDarahMgdl(WidgetTester tester, dynamic param1) async {
  Konteks.kadar = (param1 as num).toDouble();
}
