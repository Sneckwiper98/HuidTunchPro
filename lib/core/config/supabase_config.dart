// ignore_for_file: deprecated_member_use
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Replace these with your actual Supabase project URL and anon public key
  // You can also use String.fromEnvironment for CI/CD builds
  static String url = const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://xyzcompany.supabase.co',
  );

  static String anonKey = const String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...',
  );

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize({String? customUrl, String? customKey}) async {
    final finalUrl = customUrl ?? url;
    final finalKey = customKey ?? anonKey;

    await Supabase.initialize(
      url: finalUrl,
      anonKey: finalKey,
      debug: false,
    );
  }
}
