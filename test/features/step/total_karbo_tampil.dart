import 'package:flutter_test/flutter_test.dart';

/// Usage: total karbo {'40.5 g karbo'} tampil
Future<void> totalKarboTampil(WidgetTester tester, String param1) async {
  expect(find.text(param1), findsOneWidget);
}
