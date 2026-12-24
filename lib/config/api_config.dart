import 'package:flutter/foundation.dart';

/// Konfigurasi koneksi backend FastAPI + MySQL dan layanan AI AIEM.
///
/// Secara default otomatis terhubung ke backend FastAPI:
/// - Android emulator: `http://10.0.2.2:8000/api/v1`
/// - Web / Desktop / iOS Simulator: `http://127.0.0.1:8000/api/v1`
///
/// Untuk produksi VPS, timpa melalui `--dart-define`:
/// `--dart-define=API_BASE_URL=https://api.domain-anda.com/api/v1`
class ApiConfig {
  ApiConfig._();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// URL dasar FastAPI backend (selalu aktif, tanpa mode offline/dummy).
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static bool get isApiConfigured => apiBaseUrl.isNotEmpty;

  static const Duration apiTimeout = Duration(seconds: 20);

  /// AI Gateway terintegrasi penuh ke FastAPI backend
  /// (`/api/v1/projects/{project_id}/ai/...`).
  static bool get isAiGatewayConfigured => isApiConfigured;

  static const Duration aiTimeout = Duration(seconds: 45);
}
