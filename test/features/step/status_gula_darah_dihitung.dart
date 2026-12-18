import 'package:flutter_test/flutter_test.dart';
import 'package:glucosee/services/medic_service.dart';
import '../../bdd_konteks.dart';

/// Usage: status gula darah dihitung
Future<void> statusGulaDarahDihitung(WidgetTester tester) async {
  Konteks.status = MedicService.conditionFromLevel(Konteks.kadar);
}
