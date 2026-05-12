import 'package:flutter/foundation.dart';
import 'package:student_task_manager/features/task-manager/data/local/task_manager_local.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';

class TaskController extends ChangeNotifier {
  TaskController({TaskManagerLocal? local})
    : _local = local ?? TaskManagerLocal();

  final TaskManagerLocal _local;
  List<Task> tasks = [];
  bool isLoading = false;

  Future<void> loadTasks(int userId) async {
    isLoading = true;
    notifyListeners();
    try {
      tasks = await _local.getTasks(userId);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  List<Task> favoriteTasks() => tasks.where((t) => t.isFavorite).toList();

  Future<void> toggleFavorite(Task task, int userId) async {
    final newValue = !task.isFavorite;
    await _local.updateTask(
      task.id,
      task.name,
      task.description,
      task.priority,
      task.dueDate,
      task.isCompleted,
      userId,
      isFavorite: newValue,
    );

    // update local cache
    final index = tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      tasks[index] = Task(
        id: task.id,
        name: task.name,
        description: task.description,
        priority: task.priority,
        dueDate: task.dueDate,
        isCompleted: task.isCompleted,
        isFavorite: newValue,
      );
      notifyListeners();
    } else {
      await loadTasks(userId);
    }
  }

  // Helper to refresh from DB
  Future<void> refresh(int userId) async => loadTasks(userId);
}
