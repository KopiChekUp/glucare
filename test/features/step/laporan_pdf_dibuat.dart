import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:glucosee/models/user_model.dart';
import 'package:glucosee/services/glucose_report_service.dart';
import '../../bdd_konteks.dart';

/// Usage: laporan PDF dibuat
Future<void> laporanPdfDibuat(WidgetTester tester) async {
  await initializeDateFormatting('id_ID');
  Konteks.pdf = await tester.runAsync(() => GlucoseReportService.buildReport(
        patient: UserModel(
          id: 'pasien-1',
          role: UserRole.patient,
          name: 'Budi Santoso',
          email: 'budi@contoh.test',
          diabetesType: 'Tipe 2',
        ),
        from: DateTime(2026, 12, 12),
        to: DateTime(2026, 12, 18),
        glucoseRecords: Konteks.gula,
        foodLogs: Konteks.makanan,
      ));
}
