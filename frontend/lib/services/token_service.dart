import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenService {
  static final _storage = const FlutterSecureStorage();
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  // Kept in memory after the first read: the keychain can't be read while the
  // phone is locked, and an unreadable token must not look like a signed-out user.
  static String? _access;
  static String? _refresh;

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
    try {
      await Future.wait([
        _storage.write(key: _accessKey, value: accessToken),
        _storage.write(key: _refreshKey, value: refreshToken),
      ]).timeout(const Duration(seconds: 2));
    } catch (e) {
      // Web hot restart occasionally throws here
    }
  }

  static Future<String?> getAccessToken() async => _access ??= await _read(_accessKey);

  static Future<String?> getRefreshToken() async => _refresh ??= await _read(_refreshKey);

  static Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key).timeout(const Duration(seconds: 2));
      return value == null || value.isEmpty ? null : value;
    } catch (e) {
      return null;
    }
  }

  static Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
    try {
      await Future.wait([
        _storage.delete(key: _accessKey),
        _storage.delete(key: _refreshKey),
      ]).timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('Error clearing tokens: $e');
    }
  }

  /// True while the user can stay signed in: either the access token is still
  /// good, or the refresh token can get a new one.
  static Future<bool> hasSession() async =>
      isUsable(await getAccessToken()) || isUsable(await getRefreshToken());

  /// Checks the expiry of a JWT (no verification — the server verifies).
  static bool isUsable(String? token) {
    if (token == null) return false;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = (jsonDecode(payload) as Map<String, dynamic>)['exp'] as int?;
      if (exp == null) return false;
      // Consider the token expired 60s early to allow refresh
      return DateTime.fromMillisecondsSinceEpoch(exp * 1000)
          .isAfter(DateTime.now().add(const Duration(seconds: 60)));
    } catch (_) {
      return false;
    }
  }
}
