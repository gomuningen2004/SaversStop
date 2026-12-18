import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/api_client.dart';

class AuthService {
  AuthService({
    required ApiClient api,
    required FlutterSecureStorage storage,
  })  : _api = api,
        _storage = storage;

  static const _tokenKey = 'saversstop-access-token';

  final ApiClient _api;
  final FlutterSecureStorage _storage;

  Future<bool> restoreSession() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) return false;

    _api.accessToken = token;
    try {
      await _api.getJson('/api/auth/me');
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 401) return false;
      rethrow;
    }
  }

  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    final response = await _api.postJson(
      '/api/auth/login',
      {'username': username, 'password': password},
    );
    final token = response['access_token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException('The server did not return an access token.');
    }

    await _storage.write(key: _tokenKey, value: token);
    _api.accessToken = token;
  }

  Future<void> signOut() async {
    await _storage.delete(key: _tokenKey);
    _api.accessToken = null;
  }
}
