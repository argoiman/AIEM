/// Konfigurasi backend AIEM.
///
/// Nilai diisi saat build dengan `--dart-define`, misalnya:
///   flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=... \
///               --dart-define=AI_GATEWAY_URL=https://xxx.functions.supabase.co/ai-gateway
///
/// Jangan menanam secret API penyedia AI di aplikasi. Aplikasi hanya
/// memanggil satu endpoint AI Gateway (Supabase Edge Function), dan
/// gateway yang memegang secret serta mengatur fallback model.
class ApiConfig {
  ApiConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String aiGatewayUrl = String.fromEnvironment('AI_GATEWAY_URL');

  /// Selama nilai belum diisi, aplikasi berjalan di Mode Simulasi Lokal.
  static bool get isBackendConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isAiGatewayConfigured => aiGatewayUrl.isNotEmpty;

  static const Duration aiTimeout = Duration(seconds: 25);
}
