import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _productionBaseUrl = 'https://saversstop.onrender.com';

  final http.Client _httpClient;
  String? accessToken;
  Future<void> Function()? onUnauthorized;

  String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    return _productionBaseUrl;
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    final response = await _get(_uri(path));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, Object?> body,
  ) async {
    final response = await _post(_uri(path), body);
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, Object?> body,
  ) async {
    final response = await _patch(_uri(path), body);
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final response = await _delete(_uri(path));
    return _decodeResponse(response);
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (accessToken != null) 'Authorization': 'Bearer $accessToken',
      };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<http.Response> _get(Uri uri) async {
    try {
      return await _httpClient.get(uri, headers: _headers);
    } on http.ClientException {
      throw _connectionException();
    }
  }

  Future<http.Response> _post(
    Uri uri,
    Map<String, Object?> body,
  ) async {
    try {
      return await _httpClient.post(
        uri,
        headers: _headers,
        body: jsonEncode(body),
      );
    } on http.ClientException {
      throw _connectionException();
    }
  }

  Future<http.Response> _patch(
    Uri uri,
    Map<String, Object?> body,
  ) async {
    try {
      return await _httpClient.patch(
        uri,
        headers: _headers,
        body: jsonEncode(body),
      );
    } on http.ClientException {
      throw _connectionException();
    }
  }

  Future<http.Response> _delete(Uri uri) async {
    try {
      return await _httpClient.delete(uri, headers: _headers);
    } on http.ClientException {
      throw _connectionException();
    }
  }

  ApiException _connectionException() => ApiException(
        'Cannot connect to the SaversStop server at $baseUrl. '
        'Check your internet connection and try again.',
      );

  Future<Map<String, dynamic>> _decodeResponse(
    http.Response response,
  ) async {
    Object? body;
    try {
      body = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ApiException(
          'The server returned an invalid response.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && accessToken != null) {
        await onUnauthorized?.call();
      }
      final detail = body is Map<String, dynamic> ? body['detail'] : null;
      throw ApiException(
        detail is String ? detail : 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (body is! Map<String, dynamic>) {
      throw ApiException(
        'The server returned an invalid response.',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  void close() {
    _httpClient.close();
  }
}
