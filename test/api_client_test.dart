import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lilo_clone/core/api_client.dart';

void main() {
  test('register uses the ASP.NET displayName contract and parses the token',
      () async {
    final client = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/auth/register');
        expect(jsonDecode(request.body), {
          'displayName': 'Ayo',
          'email': 'ayo@example.com',
          'password': 'correct-horse',
        });
        return http.Response(jsonEncode({'token': 'signed-token'}), 200);
      }),
    );

    expect(await client.register('Ayo', 'ayo@example.com', 'correct-horse'),
        'signed-token');
  });

  test('statistics and session lifecycle use the existing backend routes',
      () async {
    final seen = <String>[];
    final client = ApiClient(
      httpClient: MockClient((request) async {
        seen.add('${request.method} ${request.url.path}');
        expect(request.headers['authorization'], 'Bearer api-token');
        if (request.url.path == '/api/statistics/overview') {
          return http.Response(
            jsonEncode({
              'totalStudyMinutes': 10,
              'totalSessions': 1,
              'longestSessionSeconds': 600,
              'todayStudyMinutes': 10,
              'currentStreakDays': 1,
              'weeklyMinutes': List.generate(
                  7,
                  (index) => {
                        'date': '2026-11-${24 + index}',
                        'minutes': index == 6 ? 10 : 0
                      }),
            }),
            200,
          );
        }
        if (request.url.path == '/api/sessions/start') {
          expect(jsonDecode(request.body), {'mode': 'focus'});
          return http.Response(jsonEncode({'id': 'session-1'}), 200);
        }
        return http.Response('{}', 200);
      }),
    )..token = 'api-token';

    final stats = await client.stats();
    expect(stats.totalSeconds, 600);
    final session = await client.startSession('focus');
    expect(session['id'], 'session-1');
    await client.pauseSession('session-1');
    await client.resumeSession('session-1');
    await client.stopSession('session-1');
    expect(seen, [
      'GET /api/statistics/overview',
      'POST /api/sessions/start',
      'POST /api/sessions/session-1/pause',
      'POST /api/sessions/session-1/resume',
      'POST /api/sessions/session-1/stop',
    ]);
  });

  test('task create and update use DateOnly and ownership route contracts',
      () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      httpClient: MockClient((request) async {
        requests.add(request);
        final payload = request.method == 'POST'
            ? {
                'id': 'task-1',
                'title': 'Read chapter',
                'description': null,
                'dueDate': '2026-12-01',
                'priority': 'high',
                'isCompleted': false,
                'createdAtUtc': '2026-11-30T12:00:00Z',
              }
            : {
                'id': 'task-1',
                'title': 'Read chapter',
                'description': null,
                'dueDate': null,
                'priority': 'high',
                'isCompleted': true,
                'createdAtUtc': '2026-11-30T12:00:00Z',
              };
        return http.Response(
            jsonEncode(payload), request.method == 'POST' ? 201 : 200);
      }),
    )..token = 'api-token';

    final task = await client.createTask(
      title: 'Read chapter',
      dueDate: DateTime(2026, 12, 1),
      priority: 'high',
    );
    expect(task.id, 'task-1');
    expect(jsonDecode(requests.first.body)['dueDate'], '2026-12-01');
    final updated =
        await client.updateTask(task, isCompleted: true, clearDueDate: true);
    expect(updated.isCompleted, isTrue);
    expect(requests.last.url.path, '/api/tasks/task-1');
    expect(jsonDecode(requests.last.body)['dueDate'], isNull);
    expect(requests.last.method, 'PUT');
  });

  test('room, challenge, and ranking calls use authenticated REST routes',
      () async {
    final paths = <String>[];
    final client = ApiClient(
      httpClient: MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/rooms/room-1') {
          return http.Response(
              jsonEncode({
                'id': 'room-1',
                'name': 'Quiet corner',
                'description': '',
                'isPrivate': false,
                'isMember': true,
                'isOwner': false,
                'memberCount': 1,
                'participants': [],
              }),
              200);
        }
        if (request.url.path == '/api/challenges/challenge-1') {
          return http.Response(
              jsonEncode({
                'id': 'challenge-1',
                'title': 'Focus week',
                'description': '',
                'targetMinutes': 600,
                'startsAtUtc': '2026-11-30T00:00:00Z',
                'endsAtUtc': '2026-12-07T00:00:00Z',
                'isJoined': true,
                'isCreator': false,
                'myProgressMinutes': 60,
                'participants': [],
              }),
              200);
        }
        if (request.url.path == '/api/rankings/global') {
          expect(request.url.queryParameters['period'], 'weekly');
          return http.Response(
              jsonEncode({
                'period': 'weekly',
                'total': 1,
                'entries': [
                  {
                    'rank': 1,
                    'userId': 'user-1',
                    'displayName': 'Ayo',
                    'focusSeconds': 3600,
                    'level': 1,
                    'isMe': true,
                  }
                ],
              }),
              200);
        }
        return http.Response('', 204);
      }),
    )..token = 'secure-token';

    expect((await client.roomDetails('room-1')).name, 'Quiet corner');
    expect(
        (await client.challengeDetails('challenge-1')).myProgressMinutes, 60);
    expect((await client.rankings(period: 'weekly')).entries.single.rank, 1);
    await client.joinRoom('room-1');
    await client.leaveRoom('room-1');
    await client.leaveChallenge('challenge-1');
    expect(paths, [
      'GET /api/rooms/room-1',
      'GET /api/challenges/challenge-1',
      'GET /api/rankings/global',
      'POST /api/rooms/room-1/join',
      'POST /api/rooms/room-1/leave',
      'POST /api/challenges/challenge-1/leave',
    ]);
  });
}
