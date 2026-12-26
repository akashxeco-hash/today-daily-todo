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
    required this.sections,
    required this.reminders,
    required this.smartConfigs,
  });

  final List<ReminderList> lists;
  final List<ReminderSection> sections;
  final List<ReminderItem> reminders;
  final List<SmartListConfig> smartConfigs;
}

/// Abstract relational persistence contract (enables pure in-memory testing).
abstract class RemindersRepository {
  Future<RemindersSnapshot> loadAll();
  Future<void> upsertList(ReminderList list);
  Future<void> deleteList(String listId);
  Future<void> updateListOrders(List<ReminderList> lists);
  Future<void> upsertSection(ReminderSection section);
  Future<void> deleteSection(String sectionId);
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs);
  Future<void> upsertReminder(ReminderItem reminder);
  Future<void> deleteReminder(String reminderId);
  Future<void> deleteReminders(List<String> reminderIds);
  Future<void> updateReminderOrders(List<ReminderItem> reminders);
  Future<void> markCompletedByNotificationId(int notificationId);
}

/// Offline-first relational SQLite database backing the iOS 26 Liquid Glass
/// Apple Reminders replica.
class RemindersDatabase implements RemindersRepository {
  RemindersDatabase._();

  static final RemindersDatabase instance = RemindersDatabase._();

  static const String _dbName = 'apple_reminders_v3.db';
  static const int _dbVersion = 1;
  static const String defaultListId = 'default_reminders_list';
  static const String groceriesListId = 'default_groceries_list';
  static const String familyListId = 'default_family_list';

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
        is_default INTEGER NOT NULL DEFAULT 0,
        is_groceries INTEGER NOT NULL DEFAULT 0,
        is_shared INTEGER NOT NULL DEFAULT 0,
        group_name TEXT,
        view_mode TEXT NOT NULL DEFAULT 'list'
      )
    ''');

    await db.execute('''
      CREATE TABLE reminder_sections (
        id TEXT PRIMARY KEY,
        list_id TEXT NOT NULL,
        name TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        is_collapsed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (list_id) REFERENCES reminder_lists(id) ON DELETE CASCADE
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
        is_urgent INTEGER NOT NULL DEFAULT 0,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at_ms INTEGER,
        section_id TEXT,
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

    await db.execute('CREATE TABLE tags (name TEXT PRIMARY KEY)');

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

    // Seed Smart List configs (exact 6-tile iOS 26 layout).
    for (final cfg in SmartListConfig.defaults()) {
      await db.insert('smart_list_configs', cfg.toMap());
    }

    await _seedStarterData(db);
  }

  Future<void> _seedStarterData(Database db) async {
    final now = DateTime.now();
    DateTime atToday(int h, int m) => DateTime(now.year, now.month, now.day, h, m);
    DateTime inDays(int d, [int h = 9, int m = 0]) =>
        DateTime(now.year, now.month, now.day + d, h, m);

    final lists = [
      const ReminderList(
        id: defaultListId,
        name: 'Reminders',
        colorKey: 'blue',
        iconKey: 'list',
        sortOrder: 0,
        isDefault: true,
      ),
      const ReminderList(
        id: groceriesListId,
        name: 'Groceries',
        colorKey: 'green',
        iconKey: 'cart',
        sortOrder: 1,
        isGroceries: true,
      ),
      const ReminderList(
        id: 'list_camping',
        name: 'Camping Trip To-Do',
        colorKey: 'green',
        iconKey: 'leaf',
        sortOrder: 2,
        isShared: true,
        groupName: 'Travel',
      ),
      const ReminderList(
        id: 'list_packing',
        name: 'Packing List',
        colorKey: 'light_blue',
        iconKey: 'plane',
        sortOrder: 3,
        groupName: 'Travel',
      ),
      const ReminderList(
        id: familyListId,
        name: 'Family Tasks',
        colorKey: 'blue',
        iconKey: 'person',
        sortOrder: 4,
        isShared: true,
        viewMode: ListViewMode.columns,
      ),
      const ReminderList(
        id: 'list_home',
        name: 'Home & Finance',
        colorKey: 'brown',
        iconKey: 'home',
        sortOrder: 5,
      ),
    ];

    for (final l in lists) {
      await db.insert('reminder_lists', l.toMap());
    }

    final sections = [
      const ReminderSection(id: 'sec_frozen', listId: groceriesListId, name: 'Frozen Foods', sortOrder: 0),
      const ReminderSection(id: 'sec_produce', listId: groceriesListId, name: 'Produce', sortOrder: 1),
      const ReminderSection(id: 'sec_sauces', listId: groceriesListId, name: 'Sauces & Condiments', sortOrder: 2),
      const ReminderSection(id: 'sec_seafood', listId: groceriesListId, name: 'Seafood', sortOrder: 3),
      const ReminderSection(id: 'sec_alex', listId: familyListId, name: 'Alexandra', sortOrder: 0),
      const ReminderSection(id: 'sec_connie', listId: familyListId, name: 'Connie', sortOrder: 1),
    ];

    for (final s in sections) {
      await db.insert('reminder_sections', s.toMap());
    }

    Future<void> addRem(ReminderItem r) async {
      await db.insert('reminders', r.toMap());
      for (final tag in r.tags) {
        await db.insert('tags', {'name': tag}, conflictAlgorithm: ConflictAlgorithm.ignore);
        await db.insert('reminder_tags', {'reminder_id': r.id, 'tag_name': tag});
      }
      for (final sub in r.subtasks) {
        await db.insert('subtasks', sub.toMap());
      }
    }

    final seedReminders = [
      // Today — Morning / Afternoon / Tonight
      ReminderItem(
        id: 'seed_1',
        listId: familyListId,
        sectionId: 'sec_alex',
        title: 'Feed the cats 🐈',
        dueDate: atToday(9, 0),
        hasTime: true,
        repeatRule: RepeatRule.daily,
        sortOrder: 0,
        createdAt: now,
        notificationId: 1001,
        tags: const ['home'],
      ),
      ReminderItem(
        id: 'seed_2',
        listId: defaultListId,
        title: 'Feed sourdough starter',
        dueDate: atToday(9, 40),
        hasTime: true,
        isUrgent: true,
        sortOrder: 1,
        createdAt: now,
        notificationId: 1002,
      ),
      ReminderItem(
        id: 'seed_3',
        listId: defaultListId,
        title: 'Send out team progress report',
        dueDate: atToday(12, 0),
        hasTime: true,
        repeatRule: RepeatRule.weekly,
        isFlagged: true,
        sortOrder: 2,
        createdAt: now,
        notificationId: 1003,
        tags: const ['work'],
      ),
      ReminderItem(
        id: 'seed_4',
        listId: defaultListId,
        title: 'Cancel airplane tickets ✈️',
        dueDate: atToday(15, 0),
        hasTime: true,
        sortOrder: 3,
        createdAt: now,
        notificationId: 1004,
      ),
      ReminderItem(
        id: 'seed_5',
        listId: familyListId,
        sectionId: 'sec_alex',
        title: 'Pick up soil for succulents 🌵',
        dueDate: atToday(18, 0),
        hasTime: true,
        sortOrder: 4,
        createdAt: now,
        notificationId: 1005,
        tags: const ['errands', 'gardening', 'home'],
      ),
      // Groceries sectioned items
      ReminderItem(
        id: 'groc_1',
        listId: groceriesListId,
        sectionId: 'sec_frozen',
        title: 'Ice Cream',
        sortOrder: 0,
        createdAt: now,
        notificationId: 2001,
      ),
      ReminderItem(
        id: 'groc_2',
        listId: groceriesListId,
        sectionId: 'sec_produce',
        title: 'Apples 🍏',
        sortOrder: 1,
        createdAt: now,
        notificationId: 2002,
      ),
      ReminderItem(
        id: 'groc_3',
        listId: groceriesListId,
        sectionId: 'sec_produce',
        title: 'Bananas 🍌',
        sortOrder: 2,
        createdAt: now,
        notificationId: 2003,
      ),
      ReminderItem(
        id: 'groc_4',
        listId: groceriesListId,
        sectionId: 'sec_produce',
        title: 'Berries 🍓',
        sortOrder: 3,
        createdAt: now,
        notificationId: 2004,
      ),
      ReminderItem(
        id: 'groc_5',
        listId: groceriesListId,
        sectionId: 'sec_produce',
        title: 'Green Salad 🥬',
        sortOrder: 4,
        createdAt: now,
        notificationId: 2005,
      ),
      ReminderItem(
        id: 'groc_6',
        listId: groceriesListId,
        sectionId: 'sec_sauces',
        title: 'Almond Butter',
        sortOrder: 5,
        createdAt: now,
        notificationId: 2006,
      ),
      ReminderItem(
        id: 'groc_7',
        listId: groceriesListId,
        sectionId: 'sec_sauces',
        title: 'Soy Sauce',
        sortOrder: 6,
        createdAt: now,
        notificationId: 2007,
      ),
      ReminderItem(
        id: 'groc_8',
        listId: groceriesListId,
        sectionId: 'sec_seafood',
        title: 'Shrimp 🍤',
        sortOrder: 7,
        createdAt: now,
        notificationId: 2008,
      ),
      // Family Tasks board items
      ReminderItem(
        id: 'fam_1',
        listId: familyListId,
        sectionId: 'sec_alex',
        title: 'Plan Japan trip',
        notes: '• Street style & food in Tokyo\n• Ryokan in Hakone\n• Shrines in Kyoto',
        dueDate: inDays(5, 10, 0),
        hasTime: false,
        isFlagged: true,
        sortOrder: 5,
        createdAt: now,
        notificationId: 3001,
        tags: const ['travel'],
      ),
      ReminderItem(
        id: 'fam_2',
        listId: familyListId,
        sectionId: 'sec_connie',
        title: 'School fees due 📚',
        dueDate: inDays(2, 11, 0),
        hasTime: false,
        priority: ReminderPriority.high,
        sortOrder: 6,
        createdAt: now,
        notificationId: 3002,
        tags: const ['finance'],
      ),
      ReminderItem(
        id: 'fam_3',
        listId: familyListId,
        sectionId: 'sec_connie',
        title: 'Cook dinner',
        dueDate: inDays(1, 18, 30),
        hasTime: true,
        sortOrder: 7,
        createdAt: now,
        notificationId: 3003,
        tags: const ['home'],
      ),
      // Home & Travel items
      ReminderItem(
        id: 'trav_1',
        listId: 'list_camping',
        title: 'Check rain gear & tent stakes',
        dueDate: inDays(3, 14, 0),
        hasTime: false,
        sortOrder: 0,
        createdAt: now,
        notificationId: 4001,
        tags: const ['camping'],
      ),
      ReminderItem(
        id: 'trav_2',
        listId: 'list_packing',
        title: 'Pack layers, jacket & rubber boots',
        sortOrder: 0,
        createdAt: now,
        notificationId: 4002,
        tags: const ['camping'],
      ),
      ReminderItem(
        id: 'home_1',
        listId: 'list_home',
        title: 'Replace air filter',
        dueDate: inDays(10, 9, 0),
        hasTime: false,
        repeatRule: RepeatRule.monthly,
        sortOrder: 0,
        createdAt: now,
        notificationId: 5001,
        tags: const ['home', 'finance'],
      ),
    ];

    for (final r in seedReminders) {
      await addRem(r);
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

    final secRows = await db.query(
      'reminder_sections',
      orderBy: 'sort_order ASC, name ASC',
    );
    final sections = secRows.map(ReminderSection.fromMap).toList();

    final smartRows = await db.query(
      'smart_list_configs',
      orderBy: 'sort_order ASC',
    );
    final smartConfigs = smartRows.isEmpty
        ? SmartListConfig.defaults()
        : smartRows.map(SmartListConfig.fromMap).toList();

    final subtaskRows = await db.query('subtasks', orderBy: 'sort_order ASC');
    final subtasksByReminder = <String, List<SubtaskItem>>{};
    for (final row in subtaskRows) {
      final sub = SubtaskItem.fromMap(row);
      subtasksByReminder.putIfAbsent(sub.reminderId, () => []).add(sub);
    }

    final tagRows = await db.query('reminder_tags', orderBy: 'tag_name ASC');
    final tagsByReminder = <String, List<String>>{};
    for (final row in tagRows) {
      tagsByReminder
          .putIfAbsent(row['reminder_id'] as String, () => [])
          .add(row['tag_name'] as String);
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
      sections: sections,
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
    await db.delete('reminder_lists', where: 'id = ?', whereArgs: [listId]);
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
  Future<void> upsertSection(ReminderSection section) async {
    final db = await database;
    await db.insert(
      'reminder_sections',
      section.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSection(String sectionId) async {
    final db = await database;
    await db.delete('reminder_sections', where: 'id = ?', whereArgs: [sectionId]);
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

      await txn.delete('subtasks', where: 'reminder_id = ?', whereArgs: [reminder.id]);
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

      await txn.delete('reminder_tags', where: 'reminder_id = ?', whereArgs: [reminder.id]);
      final uniqueTags = reminder.tags
          .map((t) => t.trim().toLowerCase().replaceAll('#', ''))
          .where((t) => t.isNotEmpty)
          .toSet();
      for (final tag in uniqueTags) {
        await txn.insert('tags', {'name': tag}, conflictAlgorithm: ConflictAlgorithm.ignore);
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
    await db.delete('reminders', where: 'id IN ($placeholders)', whereArgs: reminderIds);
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
