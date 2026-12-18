import 'package:flutter_test/flutter_test.dart';

/// Usage: pesan {'kadar gula darah yang valid'} tampil
Future<void> pesanTampil(WidgetTester tester, String param1) async {
  expect(find.textContaining(param1), findsOneWidget);
}
