Feature: Input gula darah mandiri
  Sebagai pasien, saya ingin mencatat hasil glukometer di rumah
  dan langsung tahu statusnya, supaya keluarga ikut terpantau.

  Scenario: Hasil tinggi langsung ditandai TINGGI
    Given halaman catat gula darah terbuka
    When pasien mengetik {'180'} di kolom kadar gula
    Then label status {'TINGGI'} tampil
    And info notifikasi keluarga tampil

  Scenario: Hasil normal ditandai NORMAL
    Given halaman catat gula darah terbuka
    When pasien mengetik {'110'} di kolom kadar gula
    Then label status {'NORMAL'} tampil

  Scenario: Hasil rendah ditandai RENDAH
    Given halaman catat gula darah terbuka
    When pasien mengetik {'60'} di kolom kadar gula
    Then label status {'RENDAH'} tampil

  Scenario: Kadar tidak valid ditolak sebelum disimpan
    Given halaman catat gula darah terbuka
    When pasien mengetik {'0'} di kolom kadar gula
    And pasien menekan tombol simpan
    Then pesan {'kadar gula darah yang valid'} tampil
