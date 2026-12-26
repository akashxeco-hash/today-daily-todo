import 'package:daily_focus/data/preferences_store.dart';
import 'package:daily_focus/data/task_database.dart';
import 'package:daily_focus/models/task_item.dart';
import 'package:daily_focus/state/daily_tasks_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTaskRepo implements TaskRepository {
  final Map<String, TaskItem> items = {};

  @override
  Future<void> carryOverTasks(
    List<TaskItem> tasks,
    String targetDateKey,
    int startingOrder,
  ) async {
    var order = startingOrder;
    for (final task in tasks) {
      items[task.id] = task.copyWith(
        dateKey: targetDateKey,
        sortOrder: order++,
        isCompleted: false,
        clearCompletedAt: true,
      );
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    items.remove(id);
  }

  @override
  Future<void> deleteTasksByIds(List<String> ids) async {
    for (final id in ids) {
      items.remove(id);
    }
  }

  @override
  Future<List<String>> fetchRecentDateKeys({
    required String excludeKey,
    int limit = 14,
  }) async {
    final keys = items.values
        .map((e) => e.dateKey)
        .where((k) => k.compareTo(excludeKey) < 0)
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return keys.take(limit).toList();
  }

  @override
  Future<List<TaskItem>> fetchTasksForDate(String dateKey) async {
    final list = items.values.where((t) => t.dateKey == dateKey).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  @override
  Future<void> updateSortOrders(List<TaskItem> tasks) async {
    for (final task in tasks) {
      final existing = items[task.id];
      if (existing != null) {
        items[task.id] = existing.copyWith(sortOrder: task.sortOrder);
      }
    }
  }

  @override
  Future<void> upsertTask(TaskItem task) async {
    items[task.id] = task;
  }
}

class _InMemoryPrefs implements PreferencesRepository {
  bool moveCompleted = true;
  bool expanded = true;
  AppThemePreference theme = AppThemePreference.system;

  @override
  Future<bool> getCompletedExpanded() async => expanded;

  @override
  Future<bool> getMoveCompletedToSection() async => moveCompleted;

  @override
  Future<AppThemePreference> getThemePreference() async => theme;

  @override
  Future<void> setCompletedExpanded(bool value) async {
    expanded = value;
  }

  @override
  Future<void> setMoveCompletedToSection(bool value) async {
    moveCompleted = value;
  }

  @override
  Future<void> setThemePreference(AppThemePreference value) async {
    theme = value;
  }
}

void main() {
  late _InMemoryTaskRepo repo;
  late _InMemoryPrefs prefs;
  late DateTime fakeNow;
  late DailyTasksController controller;

  setUp(() async {
    repo = _InMemoryTaskRepo();
    prefs = _InMemoryPrefs();
    fakeNow = DateTime(2026, 12, 26, 9, 30);
    controller = DailyTasksController(
      repository: repo,
      preferences: prefs,
      clock: () => fakeNow,
    );
    await controller.initialize();
  });

  tearDown(() {
    controller.dispose();
  });

  test('formats today eyebrow date accurately', () {
    expect(controller.todayKey, '2026-12-26');
    expect(controller.yesterdayKey, '2026-12-25');
    expect(controller.formattedEyebrowDate, 'Saturday, December 26');
  });

  test('commit with createNextAfter chains vertical task entry', () async {
    final first = controller.startNewTask();
    controller.updateTaskTitle(first.id, 'Morning espresso');
    await controller.commitTask(first.id, createNextAfter: true);

    expect(controller.activeTasks.length, 2);
    expect(controller.activeTasks.first.title, 'Morning espresso');
    expect(controller.editingTaskId, controller.activeTasks.last.id);
    expect(repo.items.length, 1);
  });

  test('empty draft commits cleanly without polluting storage', () async {
    final draft = controller.startNewTask();
    expect(controller.activeTasks.length, 1);

    await controller.commitTask(draft.id, createNextAfter: false);
    expect(controller.activeTasks, isEmpty);
    expect(repo.items, isEmpty);
  });

  test('reorderActiveTasks updates both memory and repository sort order',
      () async {
    final a = controller.startNewTask();
    controller.updateTaskTitle(a.id, 'Alpha');
    await controller.commitTask(a.id, createNextAfter: true);

    final b = controller.activeTasks.last;
    controller.updateTaskTitle(b.id, 'Beta');
    await controller.commitTask(b.id, createNextAfter: true);

    final c = controller.activeTasks.last;
    controller.updateTaskTitle(c.id, 'Gamma');
    await controller.commitTask(c.id, createNextAfter: false);

    // Move Gamma (2) to top (0).
    await controller.reorderActiveTasks(2, 0);
    expect(
      controller.activeTasks.map((t) => t.title).toList(),
      ['Gamma', 'Alpha', 'Beta'],
    );
    expect(repo.items[c.id]!.sortOrder, 0);
    expect(repo.items[a.id]!.sortOrder, 1);
    expect(repo.items[b.id]!.sortOrder, 2);
  });

  test('delete and undo restores task cleanly', () async {
    final a = controller.startNewTask();
    controller.updateTaskTitle(a.id, 'Read 20 pages');
    await controller.commitTask(a.id);

    await controller.deleteTask(a.id);
    expect(controller.activeTasks, isEmpty);
    expect(controller.lastDeletedTask?.title, 'Read 20 pages');

    await controller.undoLastDelete();
    expect(controller.activeTasks.length, 1);
    expect(controller.activeTasks.first.title, 'Read 20 pages');
    expect(repo.items.containsKey(a.id), isTrue);
  });

  test('toggling completion glides task into completed section', () async {
    final a = controller.startNewTask();
    controller.updateTaskTitle(a.id, 'Ship iOS polish');
    await controller.commitTask(a.id);

    await controller.toggleCompleted(a.id);
    // Immediately held briefly in activeTasks for animation smoothness.
    expect(controller.activeTasks.length, 1);
    expect(controller.activeTasks.first.isCompleted, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 420));
    expect(controller.activeTasks, isEmpty);
    expect(controller.completedTasks.length, 1);
    expect(controller.completedTasks.first.title, 'Ship iOS polish');
  });

  test('midnight rollover opens a fresh slate and moves today into yesterday',
      () async {
    final a = controller.startNewTask();
    controller.updateTaskTitle(a.id, 'Finish presentation');
    await controller.commitTask(a.id);

    // Advance past midnight into Dec 27.
    fakeNow = DateTime(2026, 12, 27, 0, 1);
    await controller.checkForNewDay();

    expect(controller.todayKey, '2026-12-27');
    expect(controller.yesterdayKey, '2026-12-26');
    expect(controller.activeTasks, isEmpty);
    expect(controller.yesterdayTasks.length, 1);
    expect(controller.yesterdayIncompleteCount, 1);

    await controller.carryOverAllIncompleteFromYesterday();
    expect(controller.activeTasks.length, 1);
    expect(controller.activeTasks.first.title, 'Finish presentation');
    expect(controller.yesterdayTasks, isEmpty);
  });
}
