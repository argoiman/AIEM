import 'package:flutter/foundation.dart';

/// Konfigurasi koneksi backend FastAPI dan layanan AI AIEM.
///
/// Secara default otomatis terhubung ke backend lokal FastAPI:
/// - Android emulator: `http://10.0.2.2:8000/api/v1`
/// - Web / Desktop / iOS Simulator: `http://127.0.0.1:8000/api/v1`
///
/// Dapat ditimpa melalui `--dart-define`:
/// `--dart-define=API_BASE_URL=https://api.aiem.app/api/v1`
/// `--dart-define=USE_OFFLINE_DEMO=true`
class ApiConfig {
  ApiConfig._();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const bool useOfflineDemo =
      bool.fromEnvironment('USE_OFFLINE_DEMO', defaultValue: false);

  /// URL dasar FastAPI backend (selalu aktif kecuali `USE_OFFLINE_DEMO=true`).
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (useOfflineDemo) return '';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static bool get isApiConfigured => !useOfflineDemo && apiBaseUrl.isNotEmpty;

  static const Duration apiTimeout = Duration(seconds: 20);

  /// AI Gateway kini terintegrasi langsung ke FastAPI backend
  /// (`/api/v1/projects/{project_id}/ai/...`).
  static bool get isAiGatewayConfigured => isApiConfigured;

  static const Duration aiTimeout = Duration(seconds: 35);
}
