import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:student_task_manager/features/task-manager/controller/task_controller.dart';
import 'package:student_task_manager/features/auth/presentation/signup_screen.dart';
import 'package:student_task_manager/features/auth/presentation/login_screen.dart';
import 'package:student_task_manager/features/auth/presentation/profile_screen.dart';
import 'package:student_task_manager/features/task-manager/presentation/task_home_screen.dart';
import 'package:student_task_manager/features/task-manager/presentation/deadline_reminder_screen.dart';
import 'package:student_task_manager/shared/routes/app_routes.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TaskController(),
      child: MaterialApp(
        title: 'Student Task Manager',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        initialRoute: AppRoutes.login,
        routes: {
          AppRoutes.login: (_) => const LoginScreen(),
          AppRoutes.signup: (_) => const SignupScreen(),
          AppRoutes.taskManager: (_) => const TaskHomeScreen(),
          AppRoutes.deadlineReminder: (_) => const DeadlineReminderScreen(),
          AppRoutes.profile: (_) => const ProfileScreen(),
        },
      ),
    );
  }
}
