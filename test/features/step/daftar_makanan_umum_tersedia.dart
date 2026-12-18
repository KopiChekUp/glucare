import 'package:flutter_test/flutter_test.dart';
import 'package:glucosee/services/food_carb_data.dart';

/// Usage: daftar makanan umum tersedia
Future<void> daftarMakananUmumTersedia(WidgetTester tester) async {
  expect(FoodCarbData.items, isNotEmpty);
}
