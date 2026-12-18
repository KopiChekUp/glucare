/// Perkiraan kandungan karbohidrat makanan & minuman yang umum di Indonesia,
/// per satu porsi rumahan. Angkanya pembulatan dari tabel komposisi pangan
/// umum, jadi sifatnya PERKIRAAN: porsi, resep, dan merek bisa bikin beda.
class FoodCarbItem {
  final String name;
  final String portion;
  final double carbsG;
  final String category;

  const FoodCarbItem(this.name, this.portion, this.carbsG, this.category);
}

class FoodCarbData {
  static const List<FoodCarbItem> items = [
    // Makanan pokok
    FoodCarbItem('Nasi putih', '1 centong (100 g)', 28, 'Makanan pokok'),
    FoodCarbItem('Nasi merah', '1 centong (100 g)', 23, 'Makanan pokok'),
    FoodCarbItem('Nasi uduk', '1 piring (200 g)', 55, 'Makanan pokok'),
    FoodCarbItem('Nasi goreng', '1 piring', 65, 'Makanan pokok'),
    FoodCarbItem('Nasi padang / nasi bungkus', '1 porsi', 80, 'Makanan pokok'),
    FoodCarbItem('Bubur ayam', '1 mangkuk', 40, 'Makanan pokok'),
    FoodCarbItem('Lontong / ketupat', '1 potong (100 g)', 25, 'Makanan pokok'),
    FoodCarbItem('Mie instan goreng', '1 bungkus', 54, 'Makanan pokok'),
    FoodCarbItem('Mie instan kuah', '1 bungkus', 48, 'Makanan pokok'),
    FoodCarbItem('Mie ayam', '1 mangkuk', 60, 'Makanan pokok'),
    FoodCarbItem('Roti tawar putih', '1 lembar', 13, 'Makanan pokok'),
    FoodCarbItem('Roti gandum', '1 lembar', 11, 'Makanan pokok'),
    FoodCarbItem('Oatmeal', '40 g kering', 27, 'Makanan pokok'),
    FoodCarbItem('Kentang rebus', '100 g', 17, 'Makanan pokok'),
    FoodCarbItem('Singkong rebus', '100 g', 38, 'Makanan pokok'),
    FoodCarbItem('Ubi jalar rebus', '100 g', 20, 'Makanan pokok'),
    FoodCarbItem('Jagung rebus', '1 tongkol sedang', 25, 'Makanan pokok'),

    // Lauk
    FoodCarbItem('Telur rebus / dadar', '1 butir', 1, 'Lauk'),
    FoodCarbItem('Tempe goreng', '1 potong', 3, 'Lauk'),
    FoodCarbItem('Tahu goreng', '1 potong', 2, 'Lauk'),
    FoodCarbItem('Ayam goreng tepung', '1 potong', 8, 'Lauk'),
    FoodCarbItem('Ayam bakar / goreng biasa', '1 potong', 3, 'Lauk'),
    FoodCarbItem('Ikan goreng / bakar', '1 potong', 1, 'Lauk'),
    FoodCarbItem('Rendang daging', '1 potong', 4, 'Lauk'),
    FoodCarbItem('Sate ayam + bumbu kacang', '10 tusuk', 15, 'Lauk'),

    // Sayur & hidangan berkuah
    FoodCarbItem('Sayur bayam / sop sayur', '1 mangkuk', 5, 'Sayur'),
    FoodCarbItem('Sayur asem', '1 mangkuk', 10, 'Sayur'),
    FoodCarbItem('Capcay', '1 porsi', 12, 'Sayur'),
    FoodCarbItem('Gado-gado (tanpa lontong)', '1 porsi', 25, 'Sayur'),
    FoodCarbItem('Soto ayam (tanpa nasi)', '1 mangkuk', 10, 'Sayur'),
    FoodCarbItem('Bakso', '1 mangkuk', 30, 'Sayur'),

    // Buah
    FoodCarbItem('Pisang', '1 buah sedang', 27, 'Buah'),
    FoodCarbItem('Apel', '1 buah sedang', 25, 'Buah'),
    FoodCarbItem('Jeruk', '1 buah sedang', 15, 'Buah'),
    FoodCarbItem('Pepaya', '1 potong (100 g)', 11, 'Buah'),
    FoodCarbItem('Semangka', '1 potong (150 g)', 11, 'Buah'),
    FoodCarbItem('Mangga', '1 buah sedang (200 g)', 30, 'Buah'),

    // Camilan
    FoodCarbItem('Pisang goreng', '1 buah', 20, 'Camilan'),
    FoodCarbItem('Bakwan / gorengan sayur', '1 buah', 10, 'Camilan'),
    FoodCarbItem('Kerupuk', '1 genggam', 10, 'Camilan'),
    FoodCarbItem('Biskuit', '2 keping', 12, 'Camilan'),
    FoodCarbItem('Martabak manis', '1 potong', 30, 'Camilan'),
    FoodCarbItem('Kue basah (klepon, lapis, dll.)', '1 buah', 15, 'Camilan'),

    // Minuman
    FoodCarbItem('Teh / kopi tawar', '1 gelas', 0, 'Minuman'),
    FoodCarbItem('Teh manis / es teh manis', '1 gelas', 20, 'Minuman'),
    FoodCarbItem('Kopi susu sachet (3 in 1)', '1 gelas', 17, 'Minuman'),
    FoodCarbItem('Susu UHT plain', '200 ml', 10, 'Minuman'),
    FoodCarbItem('Jus jeruk', '1 gelas (250 ml)', 26, 'Minuman'),
    FoodCarbItem('Minuman bersoda', '1 kaleng (330 ml)', 35, 'Minuman'),
    FoodCarbItem('Boba / bubble tea', '1 cup', 50, 'Minuman'),
  ];

  static List<FoodCarbItem> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((i) => i.name.toLowerCase().contains(q)).toList();
  }
}
