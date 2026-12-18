Feature: Log makanan dan estimasi karbohidrat
  Sebagai pasien, saya ingin mencatat makanan beserta perkiraan
  karbohidratnya supaya pengaruhnya ke gula darah kelihatan.

  Scenario: Mencari makanan di daftar makanan umum
    Given daftar makanan umum tersedia
    When pasien mencari {'nasi'}
    Then hasil pencarian berisi {'Nasi putih'}
    And semua hasil pencarian mengandung {'nasi'}

  Scenario: Makanan yang tidak ada di daftar
    Given daftar makanan umum tersedia
    When pasien mencari {'pizza keju'}
    Then hasil pencarian kosong

  Scenario: Karbohidrat dihitung sesuai jumlah porsi
    Given halaman catat makanan terbuka
    When pasien mengetik {'pisang'} di pencarian makanan
    And pasien memilih makanan {'Pisang'}
    And pasien menambah porsi setengah
    Then total karbo {'40.5 g karbo'} tampil

  Scenario Outline: Jenis makan ditebak dari jam makan
    Given jam makan pukul {<jam>}
    Then jenis makannya {<jenis>}

    Examples:
      | jam | jenis         |
      | 7   | 'sarapan'     |
      | 12  | 'makan_siang' |
      | 19  | 'makan_malam' |
      | 22  | 'camilan'     |
