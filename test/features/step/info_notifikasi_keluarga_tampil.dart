import 'package:flutter_test/flutter_test.dart';

/// Usage: info notifikasi keluarga tampil
Future<void> infoNotifikasiKeluargaTampil(WidgetTester tester) async {
  expect(find.textContaining('keluarga yang terhubung akan otomatis diberi tahu'), findsOneWidget);
}
