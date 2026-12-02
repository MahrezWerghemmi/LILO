import '../core/api_client.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  Future<User> getProfile() async {
    return _api.profile();
  }
}
