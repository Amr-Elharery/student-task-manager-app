import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService instance = DatabaseService._constructor();

  // Increment when schema changes require migrations
  static const int _dbVersion = 3;

  DatabaseService._constructor();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    return await getDatabase();
  }

  Future<Database> getDatabase() async {
    final databaseDirPath = await getDatabasesPath();
    final databasePath = join(databaseDirPath, 'app_database.db');

    final database = await openDatabase(
      databasePath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await _createUsersTable(db);
        await _createTasksTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Example migration path: add columns introduced in v2
        if (oldVersion < 2 && newVersion >= 2) {
          // Ensure users table has photo_path
          try {
            final userCols = await db.rawQuery('PRAGMA table_info(users)');
            final hasPhoto = userCols.any((c) => c['name'] == 'photo_path');
            if (!hasPhoto) {
              await db.execute('ALTER TABLE users ADD COLUMN photo_path TEXT');
            }
          } catch (_) {}

          // Ensure tasks table has user_id and is_completed
          try {
            final taskCols = await db.rawQuery('PRAGMA table_info(tasks)');
            final hasUserId = taskCols.any((c) => c['name'] == 'user_id');
            final hasIsCompleted = taskCols.any(
              (c) => c['name'] == 'is_completed',
            );
            if (!hasUserId) {
              await db.execute(
                'ALTER TABLE tasks ADD COLUMN user_id INTEGER NOT NULL DEFAULT -1',
              );
            }
            if (!hasIsCompleted) {
              await db.execute(
                'ALTER TABLE tasks ADD COLUMN is_completed INTEGER NOT NULL DEFAULT 0',
              );
            }
          } catch (_) {}
        }
        // Migration for v3: add is_favorite to tasks
        if (oldVersion < 3 && newVersion >= 3) {
          try {
            final taskCols = await db.rawQuery('PRAGMA table_info(tasks)');
            final hasIsFavorite = taskCols.any(
              (c) => c['name'] == 'is_favorite',
            );
            if (!hasIsFavorite) {
              await db.execute(
                'ALTER TABLE tasks ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
              );
            }
          } catch (_) {}
        }
      },
    );

    _database = database;
    return database;
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        student_id TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        gender TEXT,
        level INTEGER,
        photo_path TEXT
      )
    ''');
  }

  Future<void> _createTasksTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        priority TEXT NOT NULL,
        due_date TEXT NOT NULL,
        user_id INTEGER NOT NULL,
        is_completed INTEGER NOT NULL
      )
    ''');
  }
}
