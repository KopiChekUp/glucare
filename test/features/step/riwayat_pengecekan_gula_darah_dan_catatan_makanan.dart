import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: riwayat {3} pengecekan gula darah dan {2} catatan makanan
Future<void> riwayatPengecekanGulaDarahDanCatatanMakanan(
    WidgetTester tester, num param1, num param2) async {
  final awal = DateTime(2026, 12, 12, 7);
  const kadar = [95.0, 180.0, 62.0, 130.0];
  const status = ['normal', 'tinggi', 'rendah', 'normal'];
  Konteks.gula = List.generate(param1.toInt(), (i) => {
        'glucose_level': kadar[i % 4],
        'condition_status': status[i % 4],
        'check_time': awal.add(Duration(hours: 10 * i)).toIso8601String(),
        'notes': 'Dicatat mandiri • Puasa',
        'recorded_by': 'pasien-1',
      });
  Konteks.makanan = List.generate(param2.toInt(), (i) => {
        'food_name': 'Nasi putih',
        'portion': '2 × 1 centong (100 g)',
        'carbs_g': 56,
        'meal_type': 'makan_siang',
        'carb_source': i.isEven ? 'database' : 'ai',
        'eaten_at': awal.add(Duration(hours: 5 + 10 * i)).toIso8601String(),
      });
}
