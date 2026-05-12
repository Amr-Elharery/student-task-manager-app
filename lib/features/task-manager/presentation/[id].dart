import 'package:flutter/material.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/task-manager/data/local/task_manager_local.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';

class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final int taskId;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  final AuthController _authController = AuthController();
  final TaskManagerLocal _taskManagerLocal = TaskManagerLocal();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  TaskPriority _priority = TaskPriority.medium;
  DateTime _dueDate = DateTime.now();
  bool _isCompleted = false;
  bool _initialized = false;
  bool _isFavorite = false;
  bool _saving = false;

  int? get _currentUserId => _authController.currentUserId;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return const Scaffold(body: Center(child: Text('Please login again.')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Task Details')),
      body: FutureBuilder<Task?>(
        future: _taskManagerLocal.getTaskById(widget.taskId, currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Failed to load task.'));
          }

          final task = snapshot.data;
          if (task == null) {
            return const Center(child: Text('Task not found.'));
          }

          if (!_initialized) {
            _nameController.text = task.name;
            _descriptionController.text = task.description;
            _priority = task.priority;
            _dueDate = task.dueDate;
            _isCompleted = task.isCompleted;
            _isFavorite = task.isFavorite;
            _initialized = true;
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Task Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Task name is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    minLines: 2,
                    maxLines: 4,
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Task description is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<TaskPriority>(
                    value: _priority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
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
                        _priority = value;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final selectedDate = await showDatePicker(
                              context: context,
                              initialDate: _dueDate,
                              firstDate: DateTime.now().subtract(
                                const Duration(days: 3650),
                              ),
                              lastDate: DateTime(2100),
                            );

                            if (selectedDate == null) {
                              return;
                            }

                            setState(() {
                              _dueDate = selectedDate;
                            });
                          },
                    child: Text('Due Date: ${_formatDueDate(_dueDate)}'),
                  ),
                  CheckboxListTile(
                    value: _isCompleted,
                    title: const Text('Completed'),
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value == null) {
                              return;
                            }
                            setState(() {
                              _isCompleted = value;
                            });
                          },
                  ),
                  CheckboxListTile(
                    value: _isFavorite,
                    title: const Text('Favorite'),
                    onChanged: _saving
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() {
                              _isFavorite = value;
                            });
                          },
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _saving ? null : () => _saveTask(currentUserId),
                    icon: _saving
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _deleteTask(currentUserId),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete Task'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _saveTask(int userId) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
    });

    await _taskManagerLocal.updateTask(
      widget.taskId,
      _nameController.text.trim(),
      _descriptionController.text.trim(),
      _priority,
      _dueDate,
      _isCompleted,
      userId,
      isFavorite: _isFavorite,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _saving = false;
    });
    Navigator.pop(context, true);
  }

  Future<void> _deleteTask(int userId) async {
    setState(() {
      _saving = true;
    });

    await _taskManagerLocal.deleteTask(widget.taskId, userId);

    if (!mounted) {
      return;
    }

    Navigator.pop(context, true);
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
