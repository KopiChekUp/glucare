// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/riwayat_pengecekan_gula_darah_dan_catatan_makanan.dart';
import './step/laporan_pdf_dibuat.dart';
import './step/hasilnya_file_pdf_yang_valid.dart';
import './step/riwayat_gula_darah_dengan_catatan_berisi_emoji.dart';

void main() {
  group('''Ekspor laporan PDF''', () {
    testWidgets('''Laporan dibuat dari riwayat gula darah dan makanan''',
        (tester) async {
      await riwayatPengecekanGulaDarahDanCatatanMakanan(tester, 3, 2);
      await laporanPdfDibuat(tester);
      await hasilnyaFilePdfYangValid(tester);
    });
    testWidgets('''Catatan berisi emoji tidak membuat laporan gagal''',
        (tester) async {
      await riwayatGulaDarahDenganCatatanBerisiEmoji(tester);
      await laporanPdfDibuat(tester);
      await hasilnyaFilePdfYangValid(tester);
    });
    testWidgets('''Laporan tetap bisa dibuat tanpa catatan makanan''',
        (tester) async {
      await riwayatPengecekanGulaDarahDanCatatanMakanan(tester, 2, 0);
      await laporanPdfDibuat(tester);
      await hasilnyaFilePdfYangValid(tester);
    });
  });
}
