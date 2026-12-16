class Task {
  const Task({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = 'Media',
    this.completed = false,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] is String
          ? json['description'] as String
          : '',
      priority: json['priority'] is String
          ? json['priority'] as String
          : 'Media',
      completed: json['completed'] as bool? ?? false,
    );
  }

  final int id;
  final String title;
  final String description;
  final String priority;
  final bool completed;

  Task copyWith({
    int? id,
    String? title,
    String? description,
    String? priority,
    bool? completed,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
    );
  }
}
