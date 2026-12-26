import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../models/smart_list_config.dart';
import '../models/subtask_item.dart';

/// Complete snapshot loaded from SQLite into Riverpod state.
class RemindersSnapshot {
  const RemindersSnapshot({
    required this.lists,
    required this.reminders,
    required this.smartConfigs,
  });

  final List<ReminderList> lists;
  final List<ReminderItem> reminders;
  final List<SmartListConfig> smartConfigs;
}

/// Abstract relational persistence contract (enables pure in-memory testing).
abstract class RemindersRepository {
  Future<RemindersSnapshot> loadAll();
  Future<void> upsertList(ReminderList list);
  Future<void> deleteList(String listId);
  Future<void> updateListOrders(List<ReminderList> lists);
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs);
  Future<void> upsertReminder(ReminderItem reminder);
  Future<void> deleteReminder(String reminderId);
  Future<void> deleteReminders(List<String> reminderIds);
  Future<void> updateReminderOrders(List<ReminderItem> reminders);
  Future<void> markCompletedByNotificationId(int notificationId);
}

/// Offline-first relational SQLite database backing Apple Reminders replica.
class RemindersDatabase implements RemindersRepository {
  RemindersDatabase._();

  static final RemindersDatabase instance = RemindersDatabase._();

  static const String _dbName = 'apple_reminders.db';
  static const int _dbVersion = 1;
  static const String defaultListId = 'default_reminders_list';

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;
    final dir = await getDatabasesPath();
    final path = p.join(dir, _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reminder_lists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_key TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        show_completed INTEGER NOT NULL DEFAULT 0,
        sort_option TEXT NOT NULL DEFAULT 'manual',
        is_default INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        list_id TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        url TEXT NOT NULL DEFAULT '',
        due_date_ms INTEGER,
        has_time INTEGER NOT NULL DEFAULT 0,
        repeat_rule TEXT NOT NULL DEFAULT 'never',
        priority INTEGER NOT NULL DEFAULT 0,
        is_flagged INTEGER NOT NULL DEFAULT 0,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at_ms INTEGER,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at_ms INTEGER NOT NULL,
        notification_id INTEGER NOT NULL,
        FOREIGN KEY (list_id) REFERENCES reminder_lists(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE subtasks (
        id TEXT PRIMARY KEY,
        reminder_id TEXT NOT NULL,
        title TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (reminder_id) REFERENCES reminders(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        name TEXT PRIMARY KEY
      )
    ''');

    await db.execute('''
      CREATE TABLE reminder_tags (
        reminder_id TEXT NOT NULL,
        tag_name TEXT NOT NULL,
        PRIMARY KEY (reminder_id, tag_name),
        FOREIGN KEY (reminder_id) REFERENCES reminders(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_name) REFERENCES tags(name) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE smart_list_configs (
        smart_type TEXT PRIMARY KEY,
        is_visible INTEGER NOT NULL DEFAULT 1,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_reminders_list ON reminders(list_id, is_completed, sort_order)',
    );
    await db.execute(
      'CREATE INDEX idx_reminders_due ON reminders(is_completed, due_date_ms)',
    );
    await db.execute(
      'CREATE INDEX idx_reminders_notif ON reminders(notification_id)',
    );
    await db.execute(
      'CREATE INDEX idx_subtasks_parent ON subtasks(reminder_id, sort_order)',
    );

    // Seed the default Apple blue "Reminders" list.
    await db.insert('reminder_lists', const ReminderList(
      id: defaultListId,
      name: 'Reminders',
      colorKey: 'blue',
      iconKey: 'list',
      sortOrder: 0,
      showCompleted: false,
      sortOption: SortOption.manual,
      isDefault: true,
    ).toMap());

    // Seed the 5 default Smart List configurations.
    for (final cfg in SmartListConfig.defaults()) {
      await db.insert('smart_list_configs', cfg.toMap());
    }
  }

  @override
  Future<RemindersSnapshot> loadAll() async {
    final db = await database;

    final listRows = await db.query(
      'reminder_lists',
      orderBy: 'sort_order ASC, name ASC',
    );
    final lists = listRows.map(ReminderList.fromMap).toList();

    final smartRows = await db.query(
      'smart_list_configs',
      orderBy: 'sort_order ASC',
    );
    final smartConfigs = smartRows.isEmpty
        ? SmartListConfig.defaults()
        : smartRows.map(SmartListConfig.fromMap).toList();

    final subtaskRows = await db.query(
      'subtasks',
      orderBy: 'sort_order ASC',
    );
    final subtasksByReminder = <String, List<SubtaskItem>>{};
    for (final row in subtaskRows) {
      final sub = SubtaskItem.fromMap(row);
      subtasksByReminder.putIfAbsent(sub.reminderId, () => []).add(sub);
    }

    final tagRows = await db.query(
      'reminder_tags',
      orderBy: 'tag_name ASC',
    );
    final tagsByReminder = <String, List<String>>{};
    for (final row in tagRows) {
      final rId = row['reminder_id'] as String;
      final tag = row['tag_name'] as String;
      tagsByReminder.putIfAbsent(rId, () => []).add(tag);
    }

    final reminderRows = await db.query(
      'reminders',
      orderBy: 'sort_order ASC, created_at_ms ASC',
    );
    final reminders = reminderRows.map((row) {
      final id = row['id'] as String;
      return ReminderItem.fromMap(
        row,
        tags: tagsByReminder[id] ?? const [],
        subtasks: subtasksByReminder[id] ?? const [],
      );
    }).toList();

    return RemindersSnapshot(
      lists: lists,
      reminders: reminders,
      smartConfigs: smartConfigs,
    );
  }

  @override
  Future<void> upsertList(ReminderList list) async {
    final db = await database;
    await db.insert(
      'reminder_lists',
      list.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteList(String listId) async {
    final db = await database;
    await db.delete(
      'reminder_lists',
      where: 'id = ?',
      whereArgs: [listId],
    );
    await _pruneOrphanTags(db);
  }

  @override
  Future<void> updateListOrders(List<ReminderList> lists) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final list in lists) {
        batch.update(
          'reminder_lists',
          {'sort_order': list.sortOrder},
          where: 'id = ?',
          whereArgs: [list.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs) async {
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final cfg in configs) {
        batch.insert(
          'smart_list_configs',
          cfg.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> upsertReminder(ReminderItem reminder) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'reminders',
        reminder.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Sync subtasks cleanly.
      await txn.delete(
        'subtasks',
        where: 'reminder_id = ?',
        whereArgs: [reminder.id],
      );
      for (var i = 0; i < reminder.subtasks.length; i++) {
        final sub = reminder.subtasks[i].copyWith(
          reminderId: reminder.id,
          sortOrder: i,
        );
        await txn.insert(
          'subtasks',
          sub.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // Sync normalized tags cleanly.
      await txn.delete(
        'reminder_tags',
        where: 'reminder_id = ?',
        whereArgs: [reminder.id],
      );
      final uniqueTags = reminder.tags
          .map((t) => t.trim().toLowerCase().replaceAll('#', ''))
          .where((t) => t.isNotEmpty)
          .toSet();
      for (final tag in uniqueTags) {
        await txn.insert(
          'tags',
          {'name': tag},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await txn.insert(
          'reminder_tags',
          {'reminder_id': reminder.id, 'tag_name': tag},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
    await _pruneOrphanTags(db);
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [reminderId]);
    await _pruneOrphanTags(db);
  }

  @override
  Future<void> deleteReminders(List<String> reminderIds) async {
    if (reminderIds.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(reminderIds.length, '?').join(',');
    await db.delete(
      'reminders',
      where: 'id IN ($placeholders)',
      whereArgs: reminderIds,
    );
    await _pruneOrphanTags(db);
  }

  @override
  Future<void> updateReminderOrders(List<ReminderItem> reminders) async {
    if (reminders.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final r in reminders) {
        batch.update(
          'reminders',
          {'sort_order': r.sortOrder},
          where: 'id = ?',
          whereArgs: [r.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> markCompletedByNotificationId(int notificationId) async {
    final db = await database;
    await db.update(
      'reminders',
      {
        'is_completed': 1,
        'completed_at_ms': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'notification_id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<void> _pruneOrphanTags(Database db) async {
    await db.execute('''
      DELETE FROM tags
      WHERE name NOT IN (SELECT DISTINCT tag_name FROM reminder_tags)
    ''');
  }
}
