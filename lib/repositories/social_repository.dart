import '../core/api_client.dart';

class SocialRepository {
  SocialRepository(this._api);
  final ApiClient _api;

  Future<void> sendFriendRequest(String userId) async {
    await _api.sendFriendRequest(userId);
  }
}
