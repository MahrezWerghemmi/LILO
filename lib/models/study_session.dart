class StudySession {
  const StudySession({
    required this.id,
    required this.startedAt,
    required this.durationMinutes,
    required this.subject,
  });

  final String id;
  final DateTime startedAt;
  final int durationMinutes;
  final String subject;
}
