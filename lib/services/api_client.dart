
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final List<dynamic> details;
  final String? requestId;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const [],
    this.requestId,
  });

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    http.Client? client,
    Duration? timeout,
  })  : _client = client ?? http.Client(),
        _timeout = timeout ?? ApiConfig.apiTimeout;

  final http.Client _client;
  final Duration _timeout;

  /// Callback otomatis untuk memperbarui access token via refresh token saat HTTP 401.
  Future<String?> Function()? onTokenExpired;

  String get _baseUrl => ApiConfig.apiBaseUrl.replaceFirst(
        RegExp(r'/+$'),
        '',
      );

  Future<dynamic> get(
    String path, {
    String? accessToken,
  }) {
    return request(
      'GET',
      path,
      accessToken: accessToken,
    );
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
  }) {
    return request(
      'POST',
      path,
      body: body,
      accessToken: accessToken,
    );
  }

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
  }) {
    return request(
      'PUT',
      path,
      body: body,
      accessToken: accessToken,
    );
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
  }) {
    return request(
      'PATCH',
      path,
      body: body,
      accessToken: accessToken,
    );
  }

  Future<dynamic> delete(
    String path, {
    String? accessToken,
  }) {
    return request(
      'DELETE',
      path,
      accessToken: accessToken,
    );
  }

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? accessToken,
    bool allowRefreshRetry = true,
  }) async {
    if (!ApiConfig.isApiConfigured) {
      throw const ApiException(
        statusCode: 0,
        code: 'API_NOT_CONFIGURED',
        message: 'Alamat backend AIEM belum dikonfigurasi.',
      );
    }

    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');

    final req = http.Request(method.toUpperCase(), uri);

    req.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    });

    if (accessToken != null && accessToken.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $accessToken';
    }

    if (body != null) {
      req.body = jsonEncode(body);
    }

    try {
      final streamedResponse = await _client
          .send(req)
          .timeout(_timeout);

      final response = await http.Response.fromStream(streamedResponse);

      // Auto-refresh transparan saat access token kedaluwarsa (HTTP 401)
      if (response.statusCode == 401 &&
          allowRefreshRetry &&
          accessToken != null &&
          accessToken.isNotEmpty &&
          !normalizedPath.startsWith('/auth/') &&
          onTokenExpired != null) {
        final refreshed = await onTokenExpired!.call();
        if (refreshed != null && refreshed.isNotEmpty) {
          return await request(
            method,
            path,
            body: body,
            accessToken: refreshed,
            allowRefreshRetry: false,
          );
        }
      }

      if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return null;
        }
      }

      dynamic decoded;

      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        decoded = null;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _parseError(response.statusCode, decoded);
      }

      if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
        return decoded['data'];
      }

      return decoded;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'REQUEST_TIMEOUT',
        message: 'Koneksi ke server AIEM melewati batas waktu.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Tidak dapat terhubung ke server AIEM.',
      );
    }
  }

  ApiException _parseError(int statusCode, dynamic response) {
    if (response is Map<String, dynamic>) {
      final error = response['error'];

      if (error is Map<String, dynamic>) {
        return ApiException(
          statusCode: statusCode,
          code: error['code']?.toString() ?? 'UNKNOWN_ERROR',
          message: error['message']?.toString() ??
              'Terjadi kesalahan pada server.',
          details: error['details'] is List
              ? error['details'] as List<dynamic>
              : const [],
          requestId: error['request_id']?.toString(),
        );
      }
    }

    return ApiException(
      statusCode: statusCode,
      code: 'HTTP_ERROR',
      message: 'Permintaan gagal (HTTP $statusCode).',
    );
  }

  void dispose() {
    _client.close();
  }
}
