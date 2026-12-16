class Task {
  const Task({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = 'Media',
    this.completed = false,
    this.userId = 1,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    final rawCompleted = json['isCompleted'] ?? json['completed'];
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] is String
          ? json['description'] as String
          : '',
      priority: json['priority'] is String
          ? json['priority'] as String
          : 'Media',
      completed: rawCompleted is bool ? rawCompleted : false,
      userId: json['userId'] is int ? json['userId'] as int : 1,
    );
  }

  final int id;
  final String title;
  final String description;
  final String priority;
  final bool completed;
  final int userId;

  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? priority,
    bool? completed,
    int? userId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      userId: userId ?? this.userId,
    );
  }
}
