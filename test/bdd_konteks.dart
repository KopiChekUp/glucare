import 'dart:typed_data';

import 'package:glucosee/services/food_carb_data.dart';

/// Data yang dibagi antar langkah (Given → When → Then) dalam satu skenario.
class Konteks {
  static double kadar = 0;
  static String status = '';
  static List<FoodCarbItem> hasilCari = [];
  static DateTime waktu = DateTime.now();
  static List<Map<String, dynamic>> gula = [];
  static List<Map<String, dynamic>> makanan = [];
  static Uint8List? pdf;
}
