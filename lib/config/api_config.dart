
/// Konfigurasi koneksi backend dan layanan AI AIEM.
///
/// Backend FastAPI:
/// --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
///
/// AI Gateway:
/// --dart-define=SUPABASE_URL=...
/// --dart-define=SUPABASE_ANON_KEY=...
/// --dart-define=AI_GATEWAY_URL=...
class ApiConfig {
  ApiConfig._();

  // FastAPI backend
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get isApiConfigured => apiBaseUrl.isNotEmpty;

  static const Duration apiTimeout = Duration(seconds: 30);

  // Supabase configuration (tetap dipakai oleh AI Gateway)
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String aiGatewayUrl = String.fromEnvironment('AI_GATEWAY_URL');

  static bool get isBackendConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get isAiGatewayConfigured => aiGatewayUrl.isNotEmpty;

  static const Duration aiTimeout = Duration(seconds: 25);
}
