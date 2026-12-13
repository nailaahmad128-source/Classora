import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  AuthService._();

  static const String baseUrl =
      String.fromEnvironment('CLASSORA_API_BASE_URL');

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _tokenKey = 'classora_auth_token';

  static String get _base => baseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    if (_base.isEmpty) {
      throw Exception('Classora server is not connected yet.');
    }

    final response = await http
        .post(
          Uri.parse('$_base$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid server response.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error']?.toString() ?? 'Request failed.');
    }
    return data;
  }

  static Future<void> requestOtp({
    required String phone,
    required String role,
    String? displayName,
  }) async {
    await _post('/auth/request-otp', {
      'phoneNumber': phone,
      'role': role,
      'displayName': displayName,
    });
  }

  static Future<void> verifyOtp({
    required String phone,
    required String code,
    required String role,
    String? displayName,
  }) async {
    final data = await _post('/auth/verify-otp', {
      'phoneNumber': phone,
      'code': code,
      'role': role,
      'displayName': displayName,
    });

    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw Exception('Server did not return a login token.');
    }
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<bool> restoreSession() async {
    final token = await _storage.read(key: _tokenKey);
    if (token == null || token.isEmpty || _base.isEmpty) return false;

    try {
      final response = await http.get(
        Uri.parse('$_base/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) return true;
    } catch (_) {}

    await _storage.delete(key: _tokenKey);
    return false;
  }

  static Future<void> logout() => _storage.delete(key: _tokenKey);
}
