import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/task_item.dart';

/// Abstract storage contract so the controller stays cleanly testable in memory.
abstract class TaskRepository {
  Future<List<TaskItem>> fetchTasksForDate(String dateKey);
  Future<void> upsertTask(TaskItem task);
  Future<void> deleteTask(String id);
  Future<void> deleteTasksByIds(List<String> ids);
  Future<void> updateSortOrders(List<TaskItem> tasks);
  Future<void> carryOverTasks(List<TaskItem> tasks, String targetDateKey, int startingOrder);
  Future<List<String>> fetchRecentDateKeys({required String excludeKey, int limit = 14});
}

/// Offline SQLite persistence layer backed by `sqflite`.
class TaskDatabase implements TaskRepository {
  TaskDatabase._();

  static final TaskDatabase instance = TaskDatabase._();
  static const String _dbName = 'daily_focus.db';
  static const int _dbVersion = 1;
  static const String _table = 'tasks';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _database = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_table (
        id TEXT PRIMARY KEY,
        date_key TEXT NOT NULL,
        title TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        completed_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_tasks_date_order
      ON $_table(date_key, is_completed, sort_order)
    ''');
  }

  @override
  Future<List<TaskItem>> fetchTasksForDate(String dateKey) async {
    final db = await database;
    final rows = await db.query(
      _table,
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(TaskItem.fromMap).toList();
  }

  @override
  Future<void> upsertTask(TaskItem task) async {
    final db = await database;
    await db.insert(
      _table,
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete(
      _table,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteTasksByIds(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.delete(
      _table,
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
  }

  @override
  Future<void> updateSortOrders(List<TaskItem> tasks) async {
    if (tasks.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final task in tasks) {
        batch.update(
          _table,
          {'sort_order': task.sortOrder},
          where: 'id = ?',
          whereArgs: [task.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> carryOverTasks(
    List<TaskItem> tasks,
    String targetDateKey,
    int startingOrder,
  ) async {
    if (tasks.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      var order = startingOrder;
      for (final task in tasks) {
        batch.update(
          _table,
          {
            'date_key': targetDateKey,
            'sort_order': order++,
            'is_completed': 0,
            'completed_at': null,
          },
          where: 'id = ?',
          whereArgs: [task.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<List<String>> fetchRecentDateKeys({
    required String excludeKey,
    int limit = 14,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT date_key
      FROM $_table
      WHERE date_key < ?
      ORDER BY date_key DESC
      LIMIT ?
      ''',
      [excludeKey, limit],
    );
    return rows.map((r) => r['date_key'] as String).toList();
  }
}
