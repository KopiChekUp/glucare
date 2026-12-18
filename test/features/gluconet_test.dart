// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/postingan_dibuat_menit_yang_lalu.dart';
import './step/waktu_posting_tertulis.dart';

void main() {
  group('''Waktu posting di GlucoNet''', () {
    testWidgets(
        '''Outline: Waktu posting ditampilkan relatif (0, 'Baru saja')''',
        (tester) async {
      await postinganDibuatMenitYangLalu(tester, 0);
      await waktuPostingTertulis(tester, 'Baru saja');
    });
    testWidgets(
        '''Outline: Waktu posting ditampilkan relatif (5, '5 menit lalu')''',
        (tester) async {
      await postinganDibuatMenitYangLalu(tester, 5);
      await waktuPostingTertulis(tester, '5 menit lalu');
    });
    testWidgets(
        '''Outline: Waktu posting ditampilkan relatif (120, '2 jam lalu')''',
        (tester) async {
      await postinganDibuatMenitYangLalu(tester, 120);
      await waktuPostingTertulis(tester, '2 jam lalu');
    });
    testWidgets(
        '''Outline: Waktu posting ditampilkan relatif (2880, '2 hari lalu')''',
        (tester) async {
      await postinganDibuatMenitYangLalu(tester, 2880);
      await waktuPostingTertulis(tester, '2 hari lalu');
    });
  });
}
