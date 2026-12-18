import 'package:flutter_test/flutter_test.dart';
import 'package:glucosee/services/food_log_service.dart';
import '../../bdd_konteks.dart';

/// Usage: jenis makannya {<jenis>}
Future<void> jenisMakannya(WidgetTester tester, dynamic param1) async {
  expect(MealType.guess(Konteks.waktu), param1);
}
