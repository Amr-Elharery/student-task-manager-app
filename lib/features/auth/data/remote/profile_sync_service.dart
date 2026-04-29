import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:student_task_manager/features/auth/data/models/user_model.dart';

class ProfileSyncService {
  static const String _baseUrl = String.fromEnvironment(
    'PROFILE_API_BASE_URL',
    defaultValue: '',
  );

  Future<String?> syncProfile(User user) async {
    if (_baseUrl.isEmpty) {
      return null;
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/profile'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': user.id,
          'fullName': user.fullName,
          'gender': user.gender,
          'level': user.level,
          'photoPath': user.photoPath,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return null;
      }

      return 'Profile sync failed.';
    } catch (_) {
      return 'Profile sync unavailable.';
    }
  }
}
