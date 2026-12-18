import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: riwayat gula darah dengan catatan berisi emoji
Future<void> riwayatGulaDarahDenganCatatanBerisiEmoji(WidgetTester tester) async {
  Konteks.gula = [
    {
      'glucose_level': 210,
      'condition_status': 'tinggi',
      'check_time': DateTime(2026, 12, 17, 20).toIso8601String(),
      'notes': 'Habis makan martabak 🍰🔥 “lupa” minum obat…',
    },
  ];
  Konteks.makanan = [];
}
