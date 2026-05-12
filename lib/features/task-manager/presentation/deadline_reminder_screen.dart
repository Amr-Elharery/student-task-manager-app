import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/task-manager/controller/task_controller.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';

class DeadlineReminderScreen extends StatefulWidget {
  const DeadlineReminderScreen({super.key});

  @override
  State<DeadlineReminderScreen> createState() => _DeadlineReminderScreenState();
}

class _DeadlineReminderScreenState extends State<DeadlineReminderScreen> {
  final AuthController _authController = AuthController();
  Task? _selectedTask;
  Timer? _timer;

  int? get _currentUserId => _authController.currentUserId;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) setState(() {});
    });
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    return '$day/$month/$year';
  }

  String _remainingText(Task task) {
    final now = DateTime.now();
    final diff = task.dueDate.difference(now);
    if (diff.inSeconds <= 0) {
      final overdue = now.difference(task.dueDate);
      if (overdue.inDays >= 1) return 'Overdue by ${overdue.inDays} days';
      if (overdue.inHours >= 1) return 'Overdue by ${overdue.inHours} hours';
      return 'Overdue by ${overdue.inMinutes} minutes';
    }

    if (diff.inDays >= 1) return '${diff.inDays} days';
    if (diff.inHours >= 1) return '${diff.inHours} hours';
    return '${diff.inMinutes} minutes';
  }

  @override
  Widget build(BuildContext context) {
    final userId = _currentUserId;
    if (userId == null) {
      return const Scaffold(body: Center(child: Text('Please login again.')));
    }

    final controller = Provider.of<TaskController>(context);
    if (!controller.isLoading && controller.tasks.isEmpty) {
      // load tasks if not loaded
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.loadTasks(userId);
      });
    }

    final tasks = controller.tasks;

    return Scaffold(
      appBar: AppBar(title: const Text('Deadline Reminder')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Task',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButton<Task>(
              value: _selectedTask,
              hint: const Text('Choose a task'),
              isExpanded: true,
              items: tasks
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.name)))
                  .toList(),
              onChanged: (t) {
                setState(() => _selectedTask = t);
              },
            ),
            const SizedBox(height: 24),
            if (_selectedTask != null) ...[
              Text(
                'Task Deadline: ${_formatDate(_selectedTask!.dueDate)}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Today: ${_formatDate(DateTime.now())}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Remaining: ${_remainingText(_selectedTask!)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ] else ...[
              const Text('No task selected', style: TextStyle(fontSize: 16)),
            ],
          ],
        ),
      ),
    );
  }
}
