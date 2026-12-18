import 'package:flutter_test/flutter_test.dart';
import '../../bdd_konteks.dart';

/// Usage: statusnya {<status>}
Future<void> statusnya(WidgetTester tester, dynamic param1) async {
  expect(Konteks.status, param1);
}
