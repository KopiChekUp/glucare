import 'package:flutter_test/flutter_test.dart';

/// Usage: pasien menekan tombol simpan
Future<void> pasienMenekanTombolSimpan(WidgetTester tester) async {
  final tombol = find.text('Simpan');
  await tester.ensureVisible(tombol);
  await tester.tap(tombol);
  await tester.pump();
}
