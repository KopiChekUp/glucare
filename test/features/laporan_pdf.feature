Feature: Ekspor laporan PDF
  Sebagai pasien, saya ingin mengekspor riwayat gula darah dan makanan
  ke PDF supaya bisa dikirim ke nakes.

  Scenario: Laporan dibuat dari riwayat gula darah dan makanan
    Given riwayat {3} pengecekan gula darah dan {2} catatan makanan
    When laporan PDF dibuat
    Then hasilnya file PDF yang valid

  Scenario: Catatan berisi emoji tidak membuat laporan gagal
    Given riwayat gula darah dengan catatan berisi emoji
    When laporan PDF dibuat
    Then hasilnya file PDF yang valid

  Scenario: Laporan tetap bisa dibuat tanpa catatan makanan
    Given riwayat {2} pengecekan gula darah dan {0} catatan makanan
    When laporan PDF dibuat
    Then hasilnya file PDF yang valid
