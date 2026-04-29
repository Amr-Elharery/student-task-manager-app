import 'package:student_task_manager/features/auth/data/local/auth_local.dart';
import 'package:student_task_manager/features/auth/data/models/user_model.dart';
import 'package:student_task_manager/features/auth/data/remote/profile_sync_service.dart';
import 'package:student_task_manager/shared/services/auth_session.dart';

class AuthController {
  AuthController({AuthLocal? authLocal})
    : _authLocal = authLocal ?? AuthLocal(),
      _profileSyncService = ProfileSyncService();

  final AuthLocal _authLocal;
  final ProfileSyncService _profileSyncService;

  int? get currentUserId => AuthSession.currentUserId;

  Future<User?> getCurrentUser() async {
    final userId = currentUserId;
    if (userId == null) {
      return null;
    }

    return _authLocal.getUserById(userId);
  }

  void logout() {
    AuthSession.currentUserId = null;
  }

  Future<String?> updateProfile({
    required String fullName,
    String? gender,
    int? level,
    String? photoPath,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      return 'No active user session.';
    }

    final fullNameError = validateFullName(fullName);
    if (fullNameError != null) {
      return fullNameError;
    }

    final user = await _authLocal.getUserById(userId);
    if (user == null) {
      return 'User account not found.';
    }

    user
      ..fullName = fullName.trim()
      ..gender = gender
      ..level = level
      ..photoPath = photoPath;

    await _authLocal.updateUser(user);

    final syncError = await _profileSyncService.syncProfile(user);
    if (syncError != null) {
      return syncError;
    }

    return null;
  }

  String? validateFullName(String? value) {
    final fullName = value?.trim() ?? '';
    if (fullName.isEmpty) {
      return 'Full name is required.';
    }
    if (fullName.length < 3) {
      return 'Full name must be at least 3 characters.';
    }
    return null;
  }

  String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email is required.';
    }
    final isValidEmail = RegExp(r'^\d+@stud\.fci-cu\.edu\.eg$').hasMatch(email);
    if (!isValidEmail) {
      return 'Email must be in the form studentID@stud.fci-cu.edu.eg.';
    }
    return null;
  }

  String? validateStudentId(String? value) {
    final studentId = value?.trim() ?? '';
    if (studentId.isEmpty) {
      return 'Student ID is required.';
    }
    if (studentId.length != 8) {
      return 'Student ID must be exactly 8 characters.';
    }
    if (!RegExp(r'^\d{8}$').hasMatch(studentId)) {
      return 'Student ID must contain only digits.';
    }
    return null;
  }

  String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Password is required.';
    }
    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'.*\d.*').hasMatch(password)) {
      return 'Password must contain at least one number.';
    }
    return null;
  }

  String? validateConfirmPassword(String password, String confirmPassword) {
    if (confirmPassword.isEmpty) {
      return 'Please confirm your password.';
    }
    if (password != confirmPassword) {
      return 'Passwords do not match.';
    }
    return null;
  }

  Future<String?> signup({
    required String fullName,
    required String email,
    required String studentId,
    required String password,
    String? gender,
    int? level,
  }) async {
    final fullNameError = validateFullName(fullName);
    if (fullNameError != null) {
      return fullNameError;
    }

    final emailError = validateEmail(email);
    if (emailError != null) {
      return emailError;
    }

    final studentIdError = validateStudentId(studentId);
    if (studentIdError != null) {
      return studentIdError;
    }

    if (!email.trim().startsWith(studentId.trim())) {
      return 'Student ID must match the email prefix.';
    }

    final passwordError = validatePassword(password);
    if (passwordError != null) {
      return passwordError;
    }

    final emailPrefix = email.trim().split('@').first;
    if (emailPrefix != studentId.trim()) {
      return 'Student ID must match the email prefix.';
    }

    final users = await _authLocal.getUsers();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedStudentId = studentId.trim().toLowerCase();

    final emailExists = users.any(
      (user) => user.email.trim().toLowerCase() == normalizedEmail,
    );
    if (emailExists) {
      return 'This email is already registered.';
    }

    final studentIdExists = users.any(
      (user) => user.studentId.trim().toLowerCase() == normalizedStudentId,
    );
    if (studentIdExists) {
      return 'This student ID is already registered.';
    }

    await _authLocal.register(
      User(
        fullName: fullName.trim(),
        email: email.trim(),
        studentId: studentId.trim(),
        password: password,
        gender: gender,
        level: level,
      ),
    );

    return null;
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final emailError = validateEmail(email);
    if (emailError != null) {
      return emailError;
    }

    final passwordError = validatePassword(password);
    if (passwordError != null) {
      return passwordError;
    }

    final user = await _authLocal.login(
      email: email.trim(),
      password: password,
    );

    if (user == null) {
      return 'Invalid email or password.';
    }

    if (user.id == null) {
      return 'User account is invalid.';
    }

    AuthSession.currentUserId = user.id;

    return null;
  }
}
