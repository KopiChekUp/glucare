// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/daftar_makanan_umum_tersedia.dart';
import './step/pasien_mencari.dart';
import './step/hasil_pencarian_berisi.dart';
import './step/semua_hasil_pencarian_mengandung.dart';
import './step/hasil_pencarian_kosong.dart';
import './step/halaman_catat_makanan_terbuka.dart';
import './step/pasien_mengetik_di_pencarian_makanan.dart';
import './step/pasien_memilih_makanan.dart';
import './step/pasien_menambah_porsi_setengah.dart';
import './step/total_karbo_tampil.dart';
import './step/jam_makan_pukul.dart';
import './step/jenis_makannya.dart';

void main() {
  group('''Log makanan dan estimasi karbohidrat''', () {
    testWidgets('''Mencari makanan di daftar makanan umum''', (tester) async {
      await daftarMakananUmumTersedia(tester);
      await pasienMencari(tester, 'nasi');
      await hasilPencarianBerisi(tester, 'Nasi putih');
      await semuaHasilPencarianMengandung(tester, 'nasi');
    });
    testWidgets('''Makanan yang tidak ada di daftar''', (tester) async {
      await daftarMakananUmumTersedia(tester);
      await pasienMencari(tester, 'pizza keju');
      await hasilPencarianKosong(tester);
    });
    testWidgets('''Karbohidrat dihitung sesuai jumlah porsi''', (tester) async {
      await halamanCatatMakananTerbuka(tester);
      await pasienMengetikDiPencarianMakanan(tester, 'pisang');
      await pasienMemilihMakanan(tester, 'Pisang');
      await pasienMenambahPorsiSetengah(tester);
      await totalKarboTampil(tester, '40.5 g karbo');
    });
    testWidgets(
        '''Outline: Jenis makan ditebak dari jam makan (7, 'sarapan')''',
        (tester) async {
      await jamMakanPukul(tester, 7);
      await jenisMakannya(tester, 'sarapan');
    });
    testWidgets(
        '''Outline: Jenis makan ditebak dari jam makan (12, 'makan_siang')''',
        (tester) async {
      await jamMakanPukul(tester, 12);
      await jenisMakannya(tester, 'makan_siang');
    });
    testWidgets(
        '''Outline: Jenis makan ditebak dari jam makan (19, 'makan_malam')''',
        (tester) async {
      await jamMakanPukul(tester, 19);
      await jenisMakannya(tester, 'makan_malam');
    });
    testWidgets(
        '''Outline: Jenis makan ditebak dari jam makan (22, 'camilan')''',
        (tester) async {
      await jamMakanPukul(tester, 22);
      await jenisMakannya(tester, 'camilan');
    });
  });
}
