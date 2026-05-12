import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:student_task_manager/features/auth/controller.dart';
import 'package:student_task_manager/features/task-manager/controller/task_controller.dart';
import 'package:student_task_manager/features/task-manager/presentation/[id].dart';

class FavoriteTasksScreen extends StatefulWidget {
  const FavoriteTasksScreen({super.key});

  @override
  State<FavoriteTasksScreen> createState() => _FavoriteTasksScreenState();
}

class _FavoriteTasksScreenState extends State<FavoriteTasksScreen> {
  final AuthController _authController = AuthController();

  int? get _currentUserId => _authController.currentUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = _currentUserId;
    if (userId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Provider.of<TaskController>(context, listen: false).loadTasks(userId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _currentUserId;
    if (currentUserId == null) {
      return const Scaffold(body: Center(child: Text('Please login again.')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: Consumer<TaskController>(
        builder: (context, controller, _) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final favs = controller.favoriteTasks();
          if (favs.isEmpty) {
            return const Center(child: Text('No favorite tasks yet.'));
          }

          return ListView.builder(
            itemCount: favs.length,
            itemBuilder: (context, index) {
              final task = favs[index];
              return ListTile(
                onTap: () async {
                  final changed = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailsScreen(taskId: task.id),
                    ),
                  );

                  if (changed == true) {
                    controller.loadTasks(currentUserId);
                  }
                },
                title: Text(task.name),
                subtitle: Text(
                  '${task.description} • ${task.priority.name} • ${task.dueDate.day}/${task.dueDate.month}/${task.dueDate.year}',
                ),
              );
            },
          );
        },
      ),
    );
  }
}
