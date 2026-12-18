Feature: Waktu posting di GlucoNet
  Sebagai anggota komunitas, saya ingin tahu kapan sebuah postingan dibuat.

  Scenario Outline: Waktu posting ditampilkan relatif
    Given postingan dibuat {<menit>} menit yang lalu
    Then waktu posting tertulis {<teks>}

    Examples:
      | menit | teks            |
      | 0     | 'Baru saja'     |
      | 5     | '5 menit lalu'  |
      | 120   | '2 jam lalu'    |
      | 2880  | '2 hari lalu'   |
