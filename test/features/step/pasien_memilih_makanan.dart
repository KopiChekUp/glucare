import 'package:flutter_test/flutter_test.dart';

/// Usage: pasien memilih makanan {'Pisang'}
Future<void> pasienMemilihMakanan(WidgetTester tester, String param1) async {
  await tester.tap(find.text(param1));
  await tester.pumpAndSettle();
}
