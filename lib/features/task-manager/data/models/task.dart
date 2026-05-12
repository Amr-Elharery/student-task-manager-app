class Task {
  static const _defaultPriority = TaskPriority.medium;

  final int id;
  final String name;
  final String description;
  final DateTime dueDate;
  final TaskPriority priority;
  final bool isCompleted;
  final bool isFavorite;

  Task({
    required this.id,
    required this.name,
    required this.description,
    this.priority = _defaultPriority,
    required this.dueDate,
    required this.isCompleted,
    this.isFavorite = false,
  });
}

enum TaskPriority { low, medium, high }
