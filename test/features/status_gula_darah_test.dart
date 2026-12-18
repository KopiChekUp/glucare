// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/kadar_gula_darah_mgdl.dart';
import './step/status_gula_darah_dihitung.dart';
import './step/statusnya.dart';

void main() {
  group('''Status gula darah''', () {
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (55, 'rendah')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 55);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'rendah');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (69.9, 'rendah')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 69.9);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'rendah');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (70, 'normal')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 70);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'normal');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (110, 'normal')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 110);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'normal');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (140, 'normal')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 140);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'normal');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (140.5, 'tinggi')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 140.5);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'tinggi');
    });
    testWidgets(
        '''Outline: Status ditentukan dari kadar gula darah (250, 'tinggi')''',
        (tester) async {
      await kadarGulaDarahMgdl(tester, 250);
      await statusGulaDarahDihitung(tester);
      await statusnya(tester, 'tinggi');
    });
  });
}
