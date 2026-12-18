import 'package:flutter_test/flutter_test.dart';
import 'package:glucosee/screens/patient/gluconet_page.dart';
import '../../bdd_konteks.dart';

/// Usage: waktu posting tertulis {<teks>}
Future<void> waktuPostingTertulis(WidgetTester tester, dynamic param1) async {
  expect(timeAgo(Konteks.waktu), param1);
}
