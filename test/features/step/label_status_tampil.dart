import 'package:flutter_test/flutter_test.dart';

/// Usage: label status {'TINGGI'} tampil
Future<void> labelStatusTampil(WidgetTester tester, String param1) async {
  expect(find.text(param1), findsOneWidget);
}
