import 'package:flutter_test/flutter_test.dart';
import 'package:glucosee/services/food_carb_data.dart';
import '../../bdd_konteks.dart';

/// Usage: pasien mencari {'nasi'}
Future<void> pasienMencari(WidgetTester tester, String param1) async {
  Konteks.hasilCari = FoodCarbData.search(param1);
}
