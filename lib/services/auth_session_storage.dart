import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthSessionStorage {
  AuthSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _accessTokenKey = 'aiem_access_token';
  static const String _refreshTokenKey = 'aiem_refresh_token';

  // Fallback in-memory saat berjalan di lingkungan test tanpa plugin native.
  String? _memAccessToken;
  String? _memRefreshToken;

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _memAccessToken = accessToken;
    _memRefreshToken = refreshToken;
    try {
      await _storage.write(key: _accessTokenKey, value: accessToken);
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    } catch (_) {
      // Tetap gunakan penyimpanan memori jika secure storage tidak tersedia.
    }
  }

  Future<String?> getAccessToken() async {
    if (_memAccessToken != null && _memAccessToken!.isNotEmpty) {
      return _memAccessToken;
    }
    try {
      final token = await _storage.read(key: _accessTokenKey);
      _memAccessToken = token;
      return token;
    } catch (_) {
      return _memAccessToken;
    }
  }

  Future<String?> getRefreshToken() async {
    if (_memRefreshToken != null && _memRefreshToken!.isNotEmpty) {
      return _memRefreshToken;
    }
    try {
      final token = await _storage.read(key: _refreshTokenKey);
      _memRefreshToken = token;
      return token;
    } catch (_) {
      return _memRefreshToken;
    }
  }

  Future<void> clearTokens() async {
    _memAccessToken = null;
    _memRefreshToken = null;
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } catch (_) {
      // Abaikan jika plugin tidak tersedia.
    }
  }

  Future<bool> hasSession() async {
    final accessToken = await getAccessToken();
    final refreshToken = await getRefreshToken();

    return accessToken != null &&
        accessToken.isNotEmpty &&
        refreshToken != null &&
        refreshToken.isNotEmpty;
  }
}
