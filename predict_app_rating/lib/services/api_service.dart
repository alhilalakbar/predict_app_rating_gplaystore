
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  ApiService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// URL dapat diganti melalui --dart-define=API_URL=...
  static const String _apiUrlOverride =
      String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_apiUrlOverride.isNotEmpty) {
      return _apiUrlOverride;
    }

    // Android Emulator
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8001';
    }

    // Desktop, Web, dan iOS Simulator
    return 'http://127.0.0.1:8001';
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      final decoded = jsonDecode(response.body);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw ApiException(_extractError(decoded, response.statusCode));
      }

      if (decoded is! Map<String, dynamic>) {
        throw const ApiException(
          'Format respons server tidak valid.',
        );
      }

      return decoded;
    } on TimeoutException {
      throw const ApiException(
        'Server terlalu lama merespons. Silakan coba kembali.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. '
        'Pastikan FastAPI aktif dan alamat server benar.',
      );
    } on FormatException {
      throw const ApiException(
        'Server mengirim respons dengan format yang tidak valid.',
      );
    }
  }

  String _extractError(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];

      if (detail is String) {
        return detail;
      }

      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;

        if (first is Map<String, dynamic>) {
          final location = first['loc'];
          final field = location is List && location.isNotEmpty
              ? location.last
              : 'input';

          final message = first['msg'] ?? 'Data tidak valid';

          return 'Data "$field" tidak valid: $message';
        }
      }

      if (decoded['message'] != null) {
        return decoded['message'].toString();
      }
    }

    return 'Server merespons dengan kode HTTP $statusCode.';
  }

  void dispose() {
    _client.close();
  }
}
