import 'package:student_task_manager/features/auth/data/models/user_model.dart';

abstract class AuthRepository {
  Future<int> register(User user);
  Future<User?> login({required String email, required String password});
  Future<User?> getUserById(int id);
  Future<int> updateUser(User user);
}
