class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.description,
    this.dueDate,
    this.priority = 'medium',
    this.createdAt,
  });

  final String id;
  final String title;
  final bool isCompleted;
  final String? description;
  final DateTime? dueDate;
  final String priority;
  final DateTime? createdAt;

  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
        id: json['id'].toString(),
        title: json['title'] as String? ?? '',
        isCompleted: json['isCompleted'] as bool? ?? false,
        description: json['description'] as String?,
        dueDate: json['dueDate'] == null
            ? null
            : DateTime.parse(json['dueDate'] as String),
        priority: json['priority'] as String? ?? 'medium',
        createdAt: json['createdAtUtc'] == null
            ? null
            : DateTime.parse(json['createdAtUtc'] as String).toLocal(),
      );
}
