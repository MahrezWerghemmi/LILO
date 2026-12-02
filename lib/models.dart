class Stats {
  final int streak;
  final int totalSeconds;
  final int longestSeconds;
  final int todaySeconds;
  final List<int> week; // 7 values, Monday -> Sunday, in seconds

  Stats({
    required this.streak,
    required this.totalSeconds,
    required this.longestSeconds,
    this.todaySeconds = 0,
    required this.week,
  });

  factory Stats.fromJson(Map<String, dynamic> j) => Stats(
        streak: ((j['currentStreakDays'] ?? j['streak'] ?? 0) as num).toInt(),
        totalSeconds: j['totalStudyMinutes'] != null
            ? ((j['totalStudyMinutes'] as num).toInt() * 60)
            : ((j['totalSeconds'] ?? 0) as num).toInt(),
        longestSeconds:
            ((j['longestSessionSeconds'] ?? j['longestSeconds'] ?? 0) as num)
                .toInt(),
        todaySeconds: ((j['todayStudyMinutes'] ?? 0) as num).toInt() * 60,
        week: j['weeklyMinutes'] is List
            ? (j['weeklyMinutes'] as List)
                .map((e) =>
                    ((e as Map<String, dynamic>)['minutes'] as num).toInt() *
                    60)
                .toList()
            : ((j['week'] ?? List.filled(7, 0)) as List)
                .map((e) => (e as num).toInt())
                .toList(),
      );

  /// Level 1..100, one level every 5 hours of study (tweak as you like).
  int get level => (totalSeconds ~/ (5 * 3600)).clamp(0, 100) + 1;
}

class Participant {
  final String username;
  final int seconds;
  Participant({required this.username, required this.seconds});

  factory Participant.fromJson(Map<String, dynamic> j) => Participant(
        username: j['username'] as String,
        seconds: (j['seconds'] ?? 0) as int,
      );
}

class Challenge {
  final String id;
  final String title;
  final String description;
  final int goalSeconds;
  final int participantCount;
  final int myProgressSeconds;
  final DateTime endsAt;
  final bool joined;

  Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.goalSeconds,
    required this.participantCount,
    required this.myProgressSeconds,
    required this.endsAt,
    required this.joined,
  });

  factory Challenge.fromJson(Map<String, dynamic> j) {
    final targetMinutes = (j['targetMinutes'] as num? ?? 0).toInt();
    final progressMinutes = (j['myProgressMinutes'] as num? ?? 0).toInt();
    return Challenge(
      id: j['id'].toString(),
      title: j['title'] as String? ?? '',
      description: j['description'] as String? ?? '',
      goalSeconds: targetMinutes * 60,
      participantCount: (j['participantCount'] as num? ?? 0).toInt(),
      myProgressSeconds: progressMinutes * 60,
      endsAt: DateTime.parse(j['endsAtUtc'] as String).toLocal(),
      joined: j['isJoined'] as bool? ?? false,
    );
  }
}

class Room {
  final String id;
  final String name;
  final String description;
  final String joinCode;
  final bool isPrivate;
  final bool isOwner;
  final int memberCount;
  final bool isMember;

  Room({
    required this.id,
    required this.name,
    required this.description,
    required this.joinCode,
    required this.isPrivate,
    this.isOwner = false,
    required this.memberCount,
    required this.isMember,
  });

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id: j['id'].toString(),
        name: j['name'] as String? ?? '',
        description: j['description'] as String? ?? '',
        joinCode: j['joinCode'] as String? ?? '',
        isPrivate: (j['isPrivate'] ?? false) as bool,
        isOwner: j['isOwner'] as bool? ?? false,
        memberCount: (j['memberCount'] as num? ?? 0).toInt(),
        isMember: j['isMember'] as bool? ?? false,
      );
}

String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  return '${m}m';
}
