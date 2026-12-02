import 'package:flutter_test/flutter_test.dart';
import 'package:lilo_clone/models.dart';
import 'package:lilo_clone/models/social_models.dart';

void main() {
  test('Stats parses the ASP.NET overview response', () {
    final stats = Stats.fromJson({
      'totalStudyMinutes': 125,
      'totalSessions': 6,
      'longestSessionSeconds': 2700,
      'todayStudyMinutes': 35,
      'currentStreakDays': 3,
      'weeklyMinutes': [
        {'date': '2026-11-24', 'minutes': 0},
        {'date': '2026-11-25', 'minutes': 20},
        {'date': '2026-11-26', 'minutes': 0},
        {'date': '2026-11-27', 'minutes': 30},
        {'date': '2026-11-28', 'minutes': 40},
        {'date': '2026-11-29', 'minutes': 0},
        {'date': '2026-11-30', 'minutes': 35},
      ],
    });

    expect(stats.totalSeconds, 7500);
    expect(stats.todaySeconds, 2100);
    expect(stats.longestSeconds, 2700);
    expect(stats.streak, 3);
    expect(stats.week, [0, 1200, 0, 1800, 2400, 0, 2100]);
  });

  test('room details and ranking use persisted participants and server scores',
      () {
    final room = RoomDetails.fromJson({
      'id': 'room-1',
      'name': 'Quiet room',
      'description': 'Reading',
      'isPrivate': true,
      'isMember': true,
      'isOwner': false,
      'memberCount': 1,
      'participants': [
        {
          'userId': 'user-1',
          'displayName': 'Ayo',
          'joinedAtUtc': '2026-11-30T10:00:00Z',
          'isOwner': true,
          'isMe': false,
        }
      ],
    });
    expect(room.participants.single.displayName, 'Ayo');
    expect(room.memberCount, 1);

    final ranking = RankingPage.fromJson({
      'period': 'weekly',
      'total': 1,
      'entries': [
        {
          'rank': 1,
          'userId': 'user-1',
          'displayName': 'Ayo',
          'focusSeconds': 7200,
          'level': 1,
          'isMe': true,
        }
      ],
    });
    expect(ranking.entries.single.focusSeconds, 7200);
    expect(ranking.entries.single.isMe, isTrue);
  });
}
