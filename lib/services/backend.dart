import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class BackendException implements Exception {
  BackendException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Klien REST untuk backend MockAPI.io (resource `users` dan `reviews`).
class Backend {
  Backend._();

  /// ============================================================
  /// ISI DENGAN ALAMAT PROYEK MOCKAPI KAMU, tanpa nama resource.
  /// Contoh: 'https://65f0abcd1234.mockapi.io/api/v1'
  /// (lihat panduan setup di penjelasan). Kosong = backend belum aktif.
  /// ============================================================
  static const String baseUrl =
      'https://6b239f153f297a0c91525f88.mockapi.io/api/v1';

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  static final http.Client _client = http.Client();

  static Uri _uri(String path, Map<String, String>? query) {
    final base = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  static void _ensureConfigured() {
    if (!isConfigured) {
      throw BackendException(
        'backend (MockAPI) belum dikonfigurasi di lib/services/backend.dart',
      );
    }
  }

  static dynamic _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw BackendException('server membalas ${res.statusCode}');
    }
    if (res.body.trim().isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<dynamic> get(String path, {Map<String, String>? query}) async {
    _ensureConfigured();
    try {
      final res = await _client
          .get(_uri(path, query))
          .timeout(const Duration(seconds: 20));
      // MockAPI membalas 404 saat filter tidak menemukan data apa pun.
      if (res.statusCode == 404 && query != null) return <dynamic>[];
      return _decode(res);
    } on BackendException {
      rethrow;
    } on TimeoutException {
      throw BackendException('koneksi terlalu lama');
    } catch (_) {
      throw BackendException('tidak bisa terhubung ke server');
    }
  }

  static Future<dynamic> put(String path, Map<String, dynamic> body) async {
    _ensureConfigured();
    try {
      final res = await _client
          .put(
            _uri(path, null),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      return _decode(res);
    } on BackendException {
      rethrow;
    } on TimeoutException {
      throw BackendException('koneksi terlalu lama');
    } catch (_) {
      throw BackendException('tidak bisa terhubung ke server');
    }
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    _ensureConfigured();
    try {
      final res = await _client
          .post(
            _uri(path, null),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      return _decode(res);
    } on BackendException {
      rethrow;
    } on TimeoutException {
      throw BackendException('koneksi terlalu lama');
    } catch (_) {
      throw BackendException('tidak bisa terhubung ke server');
    }
  }
}
