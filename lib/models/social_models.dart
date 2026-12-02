class RoomParticipant {
  const RoomParticipant({
    required this.userId,
    required this.displayName,
    required this.joinedAt,
    required this.isOwner,
    required this.isMe,
    this.avatarUrl,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final DateTime joinedAt;
  final bool isOwner;
  final bool isMe;

  factory RoomParticipant.fromJson(Map<String, dynamic> json) =>
      RoomParticipant(
        userId: json['userId'].toString(),
        displayName: json['displayName'] as String? ?? 'Student',
        avatarUrl: json['avatarUrl'] as String?,
        joinedAt: DateTime.parse(json['joinedAtUtc'] as String).toLocal(),
        isOwner: json['isOwner'] as bool? ?? false,
        isMe: json['isMe'] as bool? ?? false,
      );
}

class RoomDetails {
  const RoomDetails({
    required this.id,
    required this.name,
    required this.description,
    required this.isPrivate,
    required this.isMember,
    required this.isOwner,
    required this.memberCount,
    required this.participants,
    this.joinCode,
  });

  final String id;
  final String name;
  final String description;
  final bool isPrivate;
  final bool isMember;
  final bool isOwner;
  final int memberCount;
  final String? joinCode;
  final List<RoomParticipant> participants;

  factory RoomDetails.fromJson(Map<String, dynamic> json) => RoomDetails(
        id: json['id'].toString(),
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        isPrivate: json['isPrivate'] as bool? ?? false,
        isMember: json['isMember'] as bool? ?? false,
        isOwner: json['isOwner'] as bool? ?? false,
        memberCount: (json['memberCount'] as num? ?? 0).toInt(),
        joinCode: json['joinCode'] as String?,
        participants: ((json['participants'] as List<dynamic>?) ?? [])
            .map((value) =>
                RoomParticipant.fromJson(value as Map<String, dynamic>))
            .toList(),
      );
}

class RankingEntry {
  const RankingEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.focusSeconds,
    required this.level,
    required this.isMe,
    this.avatarUrl,
  });

  final int rank;
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int focusSeconds;
  final int level;
  final bool isMe;

  factory RankingEntry.fromJson(Map<String, dynamic> json) => RankingEntry(
        rank: (json['rank'] as num? ?? 0).toInt(),
        userId: json['userId'].toString(),
        displayName: json['displayName'] as String? ?? 'Student',
        avatarUrl: json['avatarUrl'] as String?,
        focusSeconds: (json['focusSeconds'] as num? ?? 0).toInt(),
        level: (json['level'] as num? ?? 1).toInt(),
        isMe: json['isMe'] as bool? ?? false,
      );
}

class RankingPage {
  const RankingPage({
    required this.period,
    required this.total,
    required this.entries,
  });

  final String period;
  final int total;
  final List<RankingEntry> entries;

  factory RankingPage.fromJson(Map<String, dynamic> json) => RankingPage(
        period: json['period'] as String? ?? 'weekly',
        total: (json['total'] as num? ?? 0).toInt(),
        entries: ((json['entries'] as List<dynamic>?) ?? [])
            .map(
                (value) => RankingEntry.fromJson(value as Map<String, dynamic>))
            .toList(),
      );
}

class ChallengeParticipant {
  const ChallengeParticipant({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.progressMinutes,
    required this.isMe,
  });

  final int rank;
  final String userId;
  final String displayName;
  final int progressMinutes;
  final bool isMe;

  factory ChallengeParticipant.fromJson(Map<String, dynamic> json) =>
      ChallengeParticipant(
        rank: (json['rank'] as num? ?? 0).toInt(),
        userId: json['userId'].toString(),
        displayName: json['displayName'] as String? ?? 'Student',
        progressMinutes: (json['progressMinutes'] as num? ?? 0).toInt(),
        isMe: json['isMe'] as bool? ?? false,
      );
}

class ChallengeDetails {
  const ChallengeDetails({
    required this.id,
    required this.title,
    required this.description,
    required this.targetMinutes,
    required this.startsAt,
    required this.endsAt,
    required this.isJoined,
    required this.isCreator,
    required this.participants,
    required this.myProgressMinutes,
  });

  final String id;
  final String title;
  final String description;
  final int targetMinutes;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isJoined;
  final bool isCreator;
  final int myProgressMinutes;
  final List<ChallengeParticipant> participants;

  factory ChallengeDetails.fromJson(Map<String, dynamic> json) =>
      ChallengeDetails(
        id: json['id'].toString(),
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        targetMinutes: (json['targetMinutes'] as num? ?? 0).toInt(),
        startsAt: DateTime.parse(json['startsAtUtc'] as String).toLocal(),
        endsAt: DateTime.parse(json['endsAtUtc'] as String).toLocal(),
        isJoined: json['isJoined'] as bool? ?? false,
        isCreator: json['isCreator'] as bool? ?? false,
        myProgressMinutes: (json['myProgressMinutes'] as num? ?? 0).toInt(),
        participants: ((json['participants'] as List<dynamic>?) ?? [])
            .map((value) =>
                ChallengeParticipant.fromJson(value as Map<String, dynamic>))
            .toList(),
      );
}
