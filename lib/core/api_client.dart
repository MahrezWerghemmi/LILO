import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';
import 'token_storage.dart';
import '../models.dart';
import '../models/study_task.dart';
import '../models/social_models.dart';
import '../models/user.dart';

class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  @override
  String toString() => message;
}

/// HTTP adapter for the ASP.NET Core API. Paths and payloads are centralized
/// here so screens do not drift from the backend's REST contracts.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  static const String baseUrl = AppConfig.apiBaseUrl;
  final http.Client _http;
  String? token;

  static Future<ApiClient> fromStoredSession() async {
    final client = ApiClient();
    client.token = await TokenStorage.read();
    return client;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri)
      ..headers.addAll(_headers)
      ..followRedirects = false;
    if (body != null) request.body = jsonEncode(body);

    final streamed =
        await _http.send(request).timeout(AppConfig.requestTimeout);
    final response = await http.Response.fromStream(streamed);
    final decoded = response.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    var message = 'Request failed (${response.statusCode}).';
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['message'] ?? decoded['title'];
      if (detail is String && detail.isNotEmpty) message = detail;
    }
    throw ApiException(response.statusCode, message);
  }

  Future<String> login(String email, String password) async {
    final response = await _send('POST', '/api/auth/login', body: {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    return response['token'] as String;
  }

  Future<String> register(
      String displayName, String email, String password) async {
    final response = await _send('POST', '/api/auth/register', body: {
      'displayName': displayName,
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    return response['token'] as String;
  }

  Future<Stats> stats() async => Stats.fromJson(
        await _send('GET', '/api/statistics/overview') as Map<String, dynamic>,
      );

  Future<User> profile() async => User.fromJson(
        await _send('GET', '/api/profile/me') as Map<String, dynamic>,
      );

  Future<User> updateProfile({
    required String displayName,
    String? avatarUrl,
    required String preferredLanguage,
  }) async =>
      User.fromJson(await _send('PUT', '/api/profile/me', body: {
        'displayName': displayName,
        'avatarUrl': avatarUrl,
        'preferredLanguage': preferredLanguage,
      }) as Map<String, dynamic>);

  Future<Map<String, dynamic>> startSession(String mode,
          {String? note}) async =>
      await _send('POST', '/api/sessions/start', body: {
        'mode': mode,
        if (note != null && note.isNotEmpty) 'note': note,
      }) as Map<String, dynamic>;

  Future<void> pauseSession(String id) async {
    await _send('POST', '/api/sessions/$id/pause');
  }

  Future<void> resumeSession(String id) async {
    await _send('POST', '/api/sessions/$id/resume');
  }

  Future<void> stopSession(String id) async {
    await _send('POST', '/api/sessions/$id/stop');
  }

  Future<List<Map<String, dynamic>>> sessions({int take = 30}) async {
    final rows =
        await _send('GET', '/api/sessions?take=$take') as List<dynamic>;
    return rows.cast<Map<String, dynamic>>();
  }

  Future<List<StudyTask>> tasks({bool? completed}) async {
    final query = completed == null ? '' : '?completed=$completed';
    final rows = await _send('GET', '/api/tasks$query') as List<dynamic>;
    return rows
        .map((row) => StudyTask.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<StudyTask> createTask({
    required String title,
    String? description,
    DateTime? dueDate,
    String priority = 'medium',
  }) async =>
      StudyTask.fromJson(await _send('POST', '/api/tasks', body: {
        'title': title,
        'description': description,
        'dueDate': dueDate == null ? null : _dateOnly(dueDate),
        'priority': priority,
      }) as Map<String, dynamic>);

  Future<StudyTask> updateTask(
    StudyTask task, {
    required bool isCompleted,
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    bool clearDueDate = false,
  }) async =>
      StudyTask.fromJson(await _send('PUT', '/api/tasks/${task.id}', body: {
        'title': title ?? task.title,
        'description': description ?? task.description,
        'dueDate': clearDueDate
            ? null
            : (dueDate ?? task.dueDate) == null
                ? null
                : _dateOnly(dueDate ?? task.dueDate!),
        'priority': priority ?? task.priority,
        'isCompleted': isCompleted,
      }) as Map<String, dynamic>);

  Future<void> deleteTask(String id) async {
    await _send('DELETE', '/api/tasks/$id');
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<List<Challenge>> challenges() async {
    final rows = await _send('GET', '/api/challenges') as List<dynamic>;
    return rows
        .map((row) => Challenge.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> createChallenge(
    String title,
    String description,
    int goalSeconds,
  ) async {
    await _send('POST', '/api/challenges', body: {
      'title': title,
      'description': description,
      'targetMinutes': goalSeconds ~/ 60,
      'endsAtUtc':
          DateTime.now().toUtc().add(const Duration(days: 7)).toIso8601String(),
    });
  }

  Future<void> joinChallenge(String id) async {
    await _send('POST', '/api/challenges/$id/join');
  }

  Future<void> leaveChallenge(String id) async {
    await _send('POST', '/api/challenges/$id/leave');
  }

  Future<ChallengeDetails> challengeDetails(String id) async =>
      ChallengeDetails.fromJson(
        await _send('GET', '/api/challenges/$id') as Map<String, dynamic>,
      );

  Future<List<Map<String, dynamic>>> friends() async {
    final rows = await _send('GET', '/api/friends') as List<dynamic>;
    return rows.cast<Map<String, dynamic>>();
  }

  Future<void> sendFriendRequest(String userId) async {
    await _send('POST', '/api/friends/$userId/request');
  }

  Future<List<Room>> rooms() async {
    final rows = await _send('GET', '/api/rooms') as List<dynamic>;
    return rows
        .map((row) => Room.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Room> createRoom(
          String name, String description, bool isPrivate) async =>
      Room.fromJson(await _send('POST', '/api/rooms', body: {
        'name': name,
        'description': description,
        'isPrivate': isPrivate,
      }) as Map<String, dynamic>);

  Future<Room> joinRoomByCode(String code) async => Room.fromJson(
        await _send(
          'POST',
          '/api/rooms/join?code=${Uri.encodeQueryComponent(code)}',
        ) as Map<String, dynamic>,
      );

  Future<RoomDetails> roomDetails(String id) async => RoomDetails.fromJson(
        await _send('GET', '/api/rooms/$id') as Map<String, dynamic>,
      );

  Future<void> joinRoom(String id) async {
    await _send('POST', '/api/rooms/$id/join');
  }

  Future<void> leaveRoom(String id) async {
    await _send('POST', '/api/rooms/$id/leave');
  }

  Future<void> deleteRoom(String id) async {
    await _send('DELETE', '/api/rooms/$id');
  }

  Future<RankingPage> rankings({
    String period = 'weekly',
    bool friendsOnly = false,
    int skip = 0,
    int take = 50,
  }) async {
    final route = friendsOnly ? 'friends' : 'global';
    final query = Uri(queryParameters: {
      'period': period,
      'skip': '$skip',
      'take': '$take',
    }).query;
    return RankingPage.fromJson(await _send(
      'GET',
      '/api/rankings/$route?$query',
    ) as Map<String, dynamic>);
  }
}
