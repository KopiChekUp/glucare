import 'package:supabase_flutter/supabase_flutter.dart';

/// Akses ke AI (AiGlo) lewat Supabase Edge Function `groq-chat`.
///
/// API key Groq TIDAK disimpan di aplikasi. Key disimpan sebagai secret
/// `GROQ_API_KEY` di Supabase (Edge Functions → Secrets), lalu function
/// `supabase/functions/groq-chat` yang meneruskan permintaan ke Groq
/// (model llama-3.3-70b-versatile). Hanya user yang sudah login yang
/// bisa memanggilnya.
class AiConfig {
  static const String functionName = 'groq-chat';

  /// Kirim percakapan ke AiGlo dan kembalikan isi jawabannya.
  /// Otomatis retry kalau Groq sedang sibuk (503) atau kena rate limit (429).
  static Future<String> chat({
    required List<Map<String, String>> messages,
    double temperature = 0.7,
    int maxTokens = 800,
    bool jsonMode = false,
  }) async {
    final body = <String, dynamic>{
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
      if (jsonMode) 'response_format': {'type': 'json_object'},
    };

    int? lastStatus;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final res = await Supabase.instance.client.functions.invoke(functionName, body: body);
        final data = res.data;
        String? content;
        if (data is Map && data['choices'] is List && (data['choices'] as List).isNotEmpty) {
          content = (data['choices'] as List).first['message']?['content'] as String?;
        }
        if (content == null || content.trim().isEmpty) {
          throw Exception('Respons AiGlo kosong');
        }
        return content.trim();
      } on FunctionException catch (e) {
        lastStatus = e.status;
        final retryable = e.status == 429 || e.status == 503;
        if (!retryable || attempt == 3) break;
        await Future.delayed(Duration(milliseconds: 800 * attempt));
      }
    }
    if (lastStatus == 429 || lastStatus == 503) {
      throw Exception('AiGlo lagi sibuk, coba lagi sebentar ya');
    }
    throw Exception('Gagal menghubungi AiGlo (status $lastStatus)');
  }
}
