import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;

import 'api_client.dart';
import 'token_storage.dart';

class AuthState extends ChangeNotifier {
  AuthState({String? initialToken, this.loading = true}) {
    api.token = initialToken;
  }

  final ApiClient api = ApiClient();
  bool loading;
  String? storageError;

  bool get isLoggedIn => api.token != null;

  Future<void> init() async {
    try {
      api.token = await TokenStorage.read();
    } catch (error) {
      storageError = 'Secure session storage is unavailable: $error';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _save(String token) async {
    await TokenStorage.write(token);
    api.token = token;
    notifyListeners();
  }

  Future<void> login(String email, String password) async =>
      _save(await api.login(email, password));

  Future<void> register(
          String displayName, String email, String password) async =>
      _save(await api.register(displayName, email, password));

  Future<void> logout() async {
    api.token = null;
    await TokenStorage.clear();
    notifyListeners();
  }
}

final authStateProvider = riverpod.ChangeNotifierProvider<AuthState>((ref) {
  final auth = AuthState();
  auth.init();
  return auth;
});
