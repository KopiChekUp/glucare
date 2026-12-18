// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/halaman_catat_gula_darah_terbuka.dart';
import './step/pasien_mengetik_di_kolom_kadar_gula.dart';
import './step/label_status_tampil.dart';
import './step/info_notifikasi_keluarga_tampil.dart';
import './step/pasien_menekan_tombol_simpan.dart';
import './step/pesan_tampil.dart';

void main() {
  group('''Input gula darah mandiri''', () {
    testWidgets('''Hasil tinggi langsung ditandai TINGGI''', (tester) async {
      await halamanCatatGulaDarahTerbuka(tester);
      await pasienMengetikDiKolomKadarGula(tester, '180');
      await labelStatusTampil(tester, 'TINGGI');
      await infoNotifikasiKeluargaTampil(tester);
    });
    testWidgets('''Hasil normal ditandai NORMAL''', (tester) async {
      await halamanCatatGulaDarahTerbuka(tester);
      await pasienMengetikDiKolomKadarGula(tester, '110');
      await labelStatusTampil(tester, 'NORMAL');
    });
    testWidgets('''Hasil rendah ditandai RENDAH''', (tester) async {
      await halamanCatatGulaDarahTerbuka(tester);
      await pasienMengetikDiKolomKadarGula(tester, '60');
      await labelStatusTampil(tester, 'RENDAH');
    });
    testWidgets('''Kadar tidak valid ditolak sebelum disimpan''',
        (tester) async {
      await halamanCatatGulaDarahTerbuka(tester);
      await pasienMengetikDiKolomKadarGula(tester, '0');
      await pasienMenekanTombolSimpan(tester);
      await pesanTampil(tester, 'kadar gula darah yang valid');
    });
  });
}
