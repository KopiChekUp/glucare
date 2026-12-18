import 'dart:convert';

import 'package:glucosee/services/ai_config.dart';
import 'package:glucosee/services/auth_service.dart';
import 'package:glucosee/services/supabase_config.dart';

class MealType {
  static const Map<String, String> labels = {
    'sarapan': 'Sarapan',
    'makan_siang': 'Makan Siang',
    'makan_malam': 'Makan Malam',
    'camilan': 'Camilan',
    'lainnya': 'Lainnya',
  };

  /// Tebakan jenis makan berdasarkan jam.
  static String guess(DateTime t) {
    final h = t.hour;
    if (h >= 4 && h < 10) return 'sarapan';
    if (h >= 11 && h < 15) return 'makan_siang';
    if (h >= 17 && h < 21) return 'makan_malam';
    return 'camilan';
  }
}

class CarbEstimate {
  final double carbsG;
  final String explanation;
  const CarbEstimate(this.carbsG, this.explanation);
}

class FoodLogService {
  static final _client = SupabaseConfig.client;
  static String get _patientId => AuthService.currentUser!.id;

  static Future<List<Map<String, dynamic>>> getFoodLogsSince(DateTime since) async {
    final rows = await _client
        .from('food_logs')
        .select()
        .eq('patient_id', _patientId)
        .gte('eaten_at', since.toUtc().toIso8601String())
        .order('eaten_at', ascending: true);
    return (rows as List).cast<Map<String, dynamic>>();
  }

  static Future<void> addFoodLog({
    required String foodName,
    required double carbsG,
    required String mealType,
    required String carbSource,
    required DateTime eatenAt,
    String? portion,
    String? notes,
  }) async {
    await _client.from('food_logs').insert({
      'patient_id': _patientId,
      'food_name': foodName,
      'portion': portion,
      'carbs_g': carbsG,
      'meal_type': mealType,
      'carb_source': carbSource,
      'notes': (notes == null || notes.isEmpty) ? null : notes,
      'eaten_at': eatenAt.toUtc().toIso8601String(),
    });
  }

  static Future<void> deleteFoodLog(String id) async {
    await _client.from('food_logs').delete().eq('id', id);
  }

  /// Minta AiGlo (Groq) memperkirakan total karbohidrat dari deskripsi
  /// makanan bebas, misal "nasi setengah piring, tempe 2, sayur lodeh".
  static Future<CarbEstimate> estimateCarbsWithAi(String description) async {
    const systemPrompt =
        'Kamu ahli gizi untuk penyandang diabetes di Indonesia. Perkirakan TOTAL '
        'karbohidrat (gram) dari makanan/minuman yang dideskripsikan pengguna, '
        'pakai porsi rumahan Indonesia yang wajar bila porsi tidak disebut. '
        'Balas HANYA dengan JSON: {"carbs_g": <angka>, "keterangan": "<rincian singkat per item, '
        'maksimal 2 kalimat, Bahasa Indonesia>"}. Kalau teks bukan makanan, balas '
        '{"carbs_g": 0, "keterangan": "Bukan makanan"}.';

    final content = await AiConfig.chat(
      messages: [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': description},
      ],
      temperature: 0.2,
      maxTokens: 300,
      jsonMode: true,
    );
    final parsed = jsonDecode(content) as Map<String, dynamic>;
    final carbs = (parsed['carbs_g'] as num?)?.toDouble();
    if (carbs == null || carbs < 0) {
      throw Exception('AiGlo tidak bisa memperkirakan karbohidratnya');
    }
    return CarbEstimate(
      double.parse(carbs.toStringAsFixed(1)),
      (parsed['keterangan'] as String?) ?? '',
    );
  }
}
