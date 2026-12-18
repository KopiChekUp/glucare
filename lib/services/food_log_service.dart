import 'dart:convert';

import 'package:http/http.dart' as http;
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
    if (!AiConfig.isConfigured) {
      throw Exception('API key AiGlo belum diisi di file .env (GROQ_API_KEY).');
    }

    const systemPrompt =
        'Kamu ahli gizi untuk penyandang diabetes di Indonesia. Perkirakan TOTAL '
        'karbohidrat (gram) dari makanan/minuman yang dideskripsikan pengguna, '
        'pakai porsi rumahan Indonesia yang wajar bila porsi tidak disebut. '
        'Balas HANYA dengan JSON: {"carbs_g": <angka>, "keterangan": "<rincian singkat per item, '
        'maksimal 2 kalimat, Bahasa Indonesia>"}. Kalau teks bukan makanan, balas '
        '{"carbs_g": 0, "keterangan": "Bukan makanan"}.';

    final body = jsonEncode({
      'model': AiConfig.groqModel,
      'temperature': 0.2,
      'max_tokens': 300,
      'response_format': {'type': 'json_object'},
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': description},
      ],
    });

    http.Response? last;
    for (var attempt = 1; attempt <= 3; attempt++) {
      final res = await http.post(
        Uri.parse(AiConfig.groqEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AiConfig.groqApiKey}',
        },
        body: body,
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final content = data['choices']?[0]?['message']?['content'] as String?;
        if (content == null) throw Exception('Respons AiGlo kosong');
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
      last = res;
      if (res.statusCode != 429 && res.statusCode != 503) break;
      await Future.delayed(Duration(milliseconds: 800 * attempt));
    }
    if (last != null && (last.statusCode == 429 || last.statusCode == 503)) {
      throw Exception('AiGlo lagi sibuk, coba lagi sebentar ya');
    }
    throw Exception('Gagal menghubungi AiGlo (status ${last?.statusCode})');
  }
}
