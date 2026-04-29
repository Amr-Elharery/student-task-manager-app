import 'package:flutter/material.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/task-manager/data/local/task_manager_local.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';
import 'package:student_task_manager/features/task-manager/presentation/[id].dart';
import 'package:student_task_manager/shared/routes/app_routes.dart';

class TaskHomeScreen extends StatefulWidget {
  const TaskHomeScreen({super.key, this.title = 'Student Task Manager'});

  final String title;

  @override
  State<TaskHomeScreen> createState() => _TaskHomeScreenState();
}

class _TaskHomeScreenState extends State<TaskHomeScreen> {
  final AuthController _authController = AuthController();
  final TaskManagerLocal _taskManagerLocal = TaskManagerLocal();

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

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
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

    return FutureBuilder<List<Task>>(
      future: _taskManagerLocal.getTasks(currentUserId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Failed to load tasks.'));
        }

        final tasks = snapshot.data ?? [];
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
                  setState(() {});
                }
              },
              onLongPress: () {
                _taskManagerLocal.deleteTask(task.id, currentUserId);
                setState(() {});
              },
              title: Text(task.name),
              subtitle: Text(
                '${task.description} • ${_formatPriority(task.priority)} • ${_formatDueDate(task.dueDate)}',
              ),
              trailing: Checkbox(
                value: task.isCompleted,
                onChanged: (value) {
                  _taskManagerLocal.updateTask(
                    task.id,
                    task.name,
                    task.description,
                    task.priority,
                    task.dueDate,
                    value!,
                    currentUserId,
                  );
                  setState(() {});
                },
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
