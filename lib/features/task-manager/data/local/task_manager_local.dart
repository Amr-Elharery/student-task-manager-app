import 'package:sqflite/sqflite.dart';
import 'package:student_task_manager/features/task-manager/data/models/task.dart';
import 'package:student_task_manager/shared/services/database_service.dart';

class TaskManagerLocal {
  TaskManagerLocal({DatabaseService? databaseService})
    : _databaseService = databaseService ?? DatabaseService.instance;

  final DatabaseService _databaseService;

  final String _tasksTable = 'tasks';
  final String _idColumn = 'id';
  final String _nameColumn = 'name';
  final String _descriptionColumn = 'description';
  final String _priorityColumn = 'priority';
  final String _dueDateColumn = 'due_date';
  final String _userIdColumn = 'user_id';
  final String _isCompletedColumn = 'is_completed';
  final String _isFavoriteColumn = 'is_favorite';

  Future<Database> get _database async => _databaseService.database;

  Future<void> _ensureTasksTable(Database db) async {
    await db.execute('''
			CREATE TABLE IF NOT EXISTS $_tasksTable
			($_idColumn INTEGER PRIMARY KEY AUTOINCREMENT,
			$_nameColumn TEXT NOT NULL,
			$_descriptionColumn TEXT NOT NULL,
			$_priorityColumn TEXT NOT NULL,
			$_dueDateColumn TEXT NOT NULL,
      $_userIdColumn INTEGER NOT NULL,
			$_isCompletedColumn INTEGER NOT NULL)
			''');

    final columns = await db.rawQuery('PRAGMA table_info($_tasksTable)');
    final hasPriorityColumn = columns.any(
      (column) => column['name'] == _priorityColumn,
    );
    final hasDueDateColumn = columns.any(
      (column) => column['name'] == _dueDateColumn,
    );
    final hasIsCompletedColumn = columns.any(
      (column) => column['name'] == _isCompletedColumn,
    );
    final hasIsFavoriteColumn = columns.any(
      (column) => column['name'] == _isFavoriteColumn,
    );

    if (!hasPriorityColumn) {
      await db.execute(
        'ALTER TABLE $_tasksTable ADD COLUMN $_priorityColumn TEXT NOT NULL DEFAULT "medium"',
      );
    }

    if (!hasDueDateColumn) {
      await db.execute(
        'ALTER TABLE $_tasksTable ADD COLUMN $_dueDateColumn TEXT NOT NULL DEFAULT ""',
      );
    }

    if (!hasIsCompletedColumn) {
      await db.execute(
        'ALTER TABLE $_tasksTable ADD COLUMN $_isCompletedColumn INTEGER NOT NULL DEFAULT 0',
      );
    }

    if (!hasIsFavoriteColumn) {
      await db.execute(
        'ALTER TABLE $_tasksTable ADD COLUMN $_isFavoriteColumn INTEGER NOT NULL DEFAULT 0',
      );
    }

    final hasUserIdColumn = columns.any(
      (column) => column['name'] == _userIdColumn,
    );

    if (!hasUserIdColumn) {
      await db.execute(
        'ALTER TABLE $_tasksTable ADD COLUMN $_userIdColumn INTEGER NOT NULL DEFAULT -1',
      );
    }
  }

  Future<void> addTask(
    String name,
    String description,
    TaskPriority priority,
    DateTime dueDate,
    int userId,
  ) async {
    final db = await _database;
    await _ensureTasksTable(db);
    await db.insert(_tasksTable, {
      _nameColumn: name,
      _descriptionColumn: description,
      _priorityColumn: priority.name,
      _dueDateColumn: dueDate.toIso8601String(),
      _userIdColumn: userId,
      _isCompletedColumn: 0,
      _isFavoriteColumn: 0,
    });
  }

  Task _mapTask(Map<String, dynamic> map) {
    return Task(
      id: map[_idColumn] as int,
      name: map[_nameColumn] as String,
      description: map[_descriptionColumn] as String,
      priority: TaskPriority.values.firstWhere(
        (priority) =>
            priority.name ==
            (map[_priorityColumn] as String? ?? TaskPriority.medium.name),
        orElse: () => TaskPriority.medium,
      ),
      dueDate:
          DateTime.tryParse(map[_dueDateColumn] as String? ?? '') ??
          DateTime.now(),
      isCompleted: map[_isCompletedColumn] == 1,
      isFavorite: map[_isFavoriteColumn] == 1,
    );
  }

  Future<List<Task>> getTasks(int userId) async {
    final db = await _database;
    await _ensureTasksTable(db);
    final List<Map<String, dynamic>> maps = await db.query(
      _tasksTable,
      where: '$_userIdColumn = ?',
      whereArgs: [userId],
    );
    return maps.map(_mapTask).toList();
  }

  Future<Task?> getTaskById(int id, int userId) async {
    final db = await _database;
    await _ensureTasksTable(db);
    final maps = await db.query(
      _tasksTable,
      where: '$_idColumn = ? AND $_userIdColumn = ?',
      whereArgs: [id, userId],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return _mapTask(maps.first);
  }

  Future<void> updateTask(
    int id,
    String name,
    String description,
    TaskPriority priority,
    DateTime dueDate,
    bool isCompleted,
    int userId,
    {
    bool? isFavorite,
  }
  ) async {
    final db = await _database;
    await _ensureTasksTable(db);
    var favoriteValue = 0;
    if (isFavorite != null) {
      favoriteValue = isFavorite ? 1 : 0;
    } else {
      final existing = await getTaskById(id, userId);
      favoriteValue = (existing?.isFavorite ?? false) ? 1 : 0;
    }
    await db.update(
      _tasksTable,
      {
        _nameColumn: name,
        _descriptionColumn: description,
        _priorityColumn: priority.name,
        _dueDateColumn: dueDate.toIso8601String(),
        _userIdColumn: userId,
        _isCompletedColumn: isCompleted ? 1 : 0,
        _isFavoriteColumn: favoriteValue,
      },
      where: '$_idColumn = ? AND $_userIdColumn = ?',
      whereArgs: [id, userId],
    );
  }

  Future<void> deleteTask(int id, int userId) async {
    final db = await _database;
    await _ensureTasksTable(db);
    await db.delete(
      _tasksTable,
      where: '$_idColumn = ? AND $_userIdColumn = ?',
      whereArgs: [id, userId],
    );
  }
}
