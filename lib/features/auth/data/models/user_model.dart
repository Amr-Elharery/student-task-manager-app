class User {
  int? id;
  String fullName;
  String email;
  String studentId;
  String password;
  String? gender;
  int? level;

  User({
    this.id,
    required this.fullName,
    required this.email,
    required this.studentId,
    required this.password,
    this.gender,
    this.level,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'student_id': studentId,
      'password': password,
      'gender': gender,
      'level': level,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      studentId: map['student_id'] as String,
      password: map['password'] as String,
      gender: map['gender'] as String?,
      level: map['level'] as int?,
    );
  }
}
