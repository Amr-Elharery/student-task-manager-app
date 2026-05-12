import 'package:flutter/material.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/task-manager/data/local/task_manager_local.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';
import 'package:student_task_manager/features/task-manager/presentation/[id].dart';
import 'package:student_task_manager/features/task-manager/presentation/favorite_tasks_screen.dart';
import 'package:student_task_manager/shared/routes/app_routes.dart';
import 'package:provider/provider.dart';
import 'package:student_task_manager/features/task-manager/controller/task_controller.dart';

class TaskHomeScreen extends StatefulWidget {
  const TaskHomeScreen({super.key, this.title = 'Student Task Manager'});

  final String title;

  @override
  State<TaskHomeScreen> createState() => _TaskHomeScreenState();
}

class _TaskHomeScreenState extends State<TaskHomeScreen> {
  final AuthController _authController = AuthController();
  final TaskManagerLocal _taskManagerLocal = TaskManagerLocal();
  bool _controllerInitialized = false;

  String _taskName = '';
  String _taskDescription = '';
  TaskPriority _taskPriority = TaskPriority.medium;
  DateTime _taskDueDate = DateTime.now();

  int? get _currentUserId => _authController.currentUserId;

  @override
  Widget build(BuildContext context) {
    if (_currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          backgroundColor: Colors.deepPurple[500],
          actions: [
            IconButton(
              onPressed: _openProfile,
              icon: const Icon(Icons.person),
              tooltip: 'Profile',
            ),
            IconButton(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
            ),
          ],
        ),
        body: const Center(child: Text('Please login again.')),
      );
    }

    final controller = Provider.of<TaskController>(context);

    if (!_controllerInitialized && _currentUserId != null) {
      controller.loadTasks(_currentUserId!);
      _controllerInitialized = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoriteTasksScreen()),
              );
            },
            icon: const Icon(Icons.star),
            tooltip: 'Favorites',
          ),
          IconButton(
            onPressed: _openProfile,
            icon: const Icon(Icons.person),
            tooltip: 'Profile',
          ),
          IconButton(
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.deadlineReminder);
            },
            icon: const Icon(Icons.timer),
            tooltip: 'Deadline Reminder',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      floatingActionButton: _addTaskButton(),
      body: _taskList(),
    );
  }

  void _logout() {
    _authController.logout();
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  void _openProfile() {
    Navigator.pushNamed(context, AppRoutes.profile);
  }

  Widget _addTaskButton() {
    return FloatingActionButton(
      onPressed: () {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Add Task'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(hintText: 'Task Name'),
                  onChanged: (value) {
                    _taskName = value;
                  },
                ),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Task Description',
                  ),
                  onChanged: (value) {
                    _taskDescription = value;
                  },
                ),
                DropdownButtonFormField<TaskPriority>(
                  value: _taskPriority,
                  decoration: const InputDecoration(hintText: 'Priority'),
                  items: TaskPriority.values
                      .map(
                        (priority) => DropdownMenuItem(
                          value: priority,
                          child: Text(_formatPriority(priority)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _taskPriority = value;
                    });
                  },
                ),
                TextButton(
                  onPressed: () async {
                    final selectedDate = await showDatePicker(
                      context: context,
                      initialDate: _taskDueDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );

                    if (selectedDate == null) {
                      return;
                    }

                    setState(() {
                      _taskDueDate = selectedDate;
                    });
                  },
                  child: Text(_formatDueDate(_taskDueDate)),
                ),
                MaterialButton(
                  color: Colors.blue,
                  onPressed: () {
                    if (_taskName.isEmpty || _taskDescription.isEmpty) {
                      return;
                    }

                    final currentUserId = _currentUserId;
                    if (currentUserId == null) {
                      return;
                    }

                    _taskManagerLocal.addTask(
                      _taskName,
                      _taskDescription,
                      _taskPriority,
                      _taskDueDate,
                      currentUserId,
                    );
                    setState(() {
                      _taskName = '';
                      _taskDescription = '';
                      _taskPriority = TaskPriority.medium;
                      _taskDueDate = DateTime.now();
                    });
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Add',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: const Icon(Icons.add),
    );
  }

  Widget _taskList() {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return const SizedBox.shrink();
    }

    return Consumer<TaskController>(
      builder: (context, controller, _) {
        if (controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final tasks = controller.tasks;
        if (tasks.isEmpty) {
          return const Center(
            child: Text('No tasks yet. Tap + to add your first task.'),
          );
        }

        return ListView.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return ListTile(
              onTap: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaskDetailsScreen(taskId: task.id),
                  ),
                );

                if (changed == true) {
                  controller.refresh(currentUserId);
                }
              },
              onLongPress: () async {
                await _taskManagerLocal.deleteTask(task.id, currentUserId);
                controller.refresh(currentUserId);
              },
              title: Text(task.name),
              subtitle: Text(
                '${task.description} • ${_formatPriority(task.priority)} • ${_formatDueDate(task.dueDate)}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      task.isFavorite ? Icons.star : Icons.star_border,
                      color: task.isFavorite ? Colors.amber : null,
                    ),
                    onPressed: () =>
                        controller.toggleFavorite(task, currentUserId),
                  ),
                  Checkbox(
                    value: task.isCompleted,
                    onChanged: (value) async {
                      await _taskManagerLocal.updateTask(
                        task.id,
                        task.name,
                        task.description,
                        task.priority,
                        task.dueDate,
                        value!,
                        currentUserId,
                      );
                      controller.refresh(currentUserId);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatPriority(TaskPriority priority) {
    final priorityName = priority.name;
    return priorityName[0].toUpperCase() + priorityName.substring(1);
  }

  String _formatDueDate(DateTime dueDate) {
    final day = dueDate.day.toString().padLeft(2, '0');
    final month = dueDate.month.toString().padLeft(2, '0');
    final year = dueDate.year.toString();
    return '$day/$month/$year';
  }
}
