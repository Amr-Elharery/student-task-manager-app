import 'package:student_task_manager/features/auth/data/local/auth_local.dart';
import 'package:student_task_manager/features/auth/data/models/user_model.dart';
import 'package:student_task_manager/shared/services/auth_session.dart';

class AuthController {
  AuthController({AuthLocal? authLocal})
    : _authLocal = authLocal ?? AuthLocal();

  final AuthLocal _authLocal;

  int? get currentUserId => AuthSession.currentUserId;

  void logout() {
    AuthSession.currentUserId = null;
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
    final isValidEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!isValidEmail) {
      return 'Enter a valid email address.';
    }
    if (!email.toLowerCase().endsWith('@stud.fci-cu.edu.eg')) {
      return 'Use your university email (@stud.fci-cu.edu.eg).';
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
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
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
