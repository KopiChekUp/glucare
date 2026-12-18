import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  /// Project Supabase "GluCare".
  static const String url = 'https://csirufstwfuhzdcbpwff.supabase.co';

  /// Publishable key: aman ditaruh di aplikasi karena akses data tetap
  /// dibatasi Row Level Security. JANGAN taruh secret key di sini.
  static const String publishableKey = 'sb_publishable_69SEE-T5ROdvjz3rg3tJnQ_m1vJkLsk';

  static Future<void> init() async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}
