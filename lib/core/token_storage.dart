import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage._();

  static const _tokenKey = 'lilo.accessToken';
  static const _legacyTokenKey = 'token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<String?> read() async {
    final token = await _storage.read(key: _tokenKey);
    if (token != null && token.isNotEmpty) return token;

    // Migrate the older plaintext token once, then remove the weaker copy.
    final preferences = await SharedPreferences.getInstance();
    final legacyToken = preferences.getString(_legacyTokenKey);
    if (legacyToken == null || legacyToken.isEmpty) return null;
    await _storage.write(key: _tokenKey, value: legacyToken);
    await preferences.remove(_legacyTokenKey);
    return legacyToken;
  }

  static Future<void> write(String token) async {
    await _storage.write(key: _tokenKey, value: token);
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_legacyTokenKey);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_legacyTokenKey);
  }
}
