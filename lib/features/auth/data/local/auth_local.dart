import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:student_task_manager/features/auth/data/auth_repo.dart';
import 'package:student_task_manager/features/auth/data/models/user_model.dart';
import 'package:student_task_manager/shared/services/database_service.dart';

class AuthLocal implements AuthRepository {
  AuthLocal({DatabaseService? databaseService})
    : _databaseService = databaseService ?? DatabaseService.instance;

  final DatabaseService _databaseService;

  final String _usersTable = 'users';
  final String _idColumn = 'id';
  final String _fullNameColumn = 'full_name';
  final String _emailColumn = 'email';
  final String _studentIdColumn = 'student_id';
  final String _passwordColumn = 'password';
  final String _genderColumn = 'gender';
  final String _levelColumn = 'level';
  final String _photoPathColumn = 'photo_path';

  Future<Database> get _database async => _databaseService.database;

  Future<void> _ensureUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_usersTable
      ($_idColumn INTEGER PRIMARY KEY AUTOINCREMENT,
      $_fullNameColumn TEXT NOT NULL,
      $_emailColumn TEXT NOT NULL UNIQUE,
      $_studentIdColumn TEXT NOT NULL UNIQUE,
      $_passwordColumn TEXT NOT NULL,
      $_genderColumn TEXT,
      $_levelColumn INTEGER,
      $_photoPathColumn TEXT)
      ''');

    final columns = await db.rawQuery('PRAGMA table_info($_usersTable)');
    final hasPhotoPathColumn = columns.any(
      (column) => column['name'] == _photoPathColumn,
    );

    if (!hasPhotoPathColumn) {
      await db.execute(
        'ALTER TABLE $_usersTable ADD COLUMN $_photoPathColumn TEXT',
      );
    }
  }

  @override
  Future<int> register(User user) async {
    final db = await _database;
    await _ensureUsersTable(db);
    return db.insert(_usersTable, {
      _idColumn: user.id,
      _fullNameColumn: user.fullName,
      _emailColumn: user.email,
      _studentIdColumn: user.studentId,
      _passwordColumn: _hashPassword(user.password),
      _genderColumn: user.gender,
      _levelColumn: user.level,
      _photoPathColumn: user.photoPath,
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  @override
  Future<User?> login({required String email, required String password}) async {
    final db = await _database;
    await _ensureUsersTable(db);
    final result = await db.query(
      _usersTable,
      where: '$_emailColumn = ? AND $_passwordColumn = ?',
      whereArgs: [email, _hashPassword(password)],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return User.fromMap(result.first);
  }

  @override
  Future<User?> getUserById(int id) async {
    final db = await _database;
    await _ensureUsersTable(db);
    final result = await db.query(
      _usersTable,
      where: '$_idColumn = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return User.fromMap(result.first);
  }

  Future<List<User>> getUsers() async {
    final db = await _database;
    await _ensureUsersTable(db);
    final result = await db.query(_usersTable);
    return result.map(User.fromMap).toList();
  }

  @override
  Future<int> updateUser(User user) async {
    final db = await _database;
    await _ensureUsersTable(db);
    return db.update(
      _usersTable,
      {
        _fullNameColumn: user.fullName,
        _emailColumn: user.email,
        _studentIdColumn: user.studentId,
        _passwordColumn: user.password,
        _genderColumn: user.gender,
        _levelColumn: user.level,
        _photoPathColumn: user.photoPath,
      },
      where: '$_idColumn = ?',
      whereArgs: [user.id],
    );
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }
}
