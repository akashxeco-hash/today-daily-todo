import 'package:daily_focus/data/preferences_store.dart';
import 'package:daily_focus/data/task_database.dart';
import 'package:daily_focus/main.dart';
import 'package:daily_focus/models/task_item.dart';
import 'package:daily_focus/state/daily_tasks_controller.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _EmptyRepo implements TaskRepository {
  final Map<String, TaskItem> store = {};

  @override
  Future<void> carryOverTasks(
    List<TaskItem> tasks,
    String targetDateKey,
    int startingOrder,
  ) async {}

  @override
  Future<void> deleteTask(String id) async => store.remove(id);

  @override
  Future<void> deleteTasksByIds(List<String> ids) async {
    for (final id in ids) {
      store.remove(id);
    }
  }

  @override
  Future<List<String>> fetchRecentDateKeys({
    required String excludeKey,
    int limit = 14,
  }) async =>
      const [];

  @override
  Future<List<TaskItem>> fetchTasksForDate(String dateKey) async =>
      store.values.where((t) => t.dateKey == dateKey).toList();

  @override
  Future<void> updateSortOrders(List<TaskItem> tasks) async {}

  @override
  Future<void> upsertTask(TaskItem task) async {
    store[task.id] = task;
  }
}

class _StubPrefs implements PreferencesRepository {
  AppThemePreference theme = AppThemePreference.light;
  bool moveCompleted = true;
  bool expanded = true;

  @override
  Future<bool> getCompletedExpanded() async => expanded;

  @override
  Future<bool> getMoveCompletedToSection() async => moveCompleted;

  @override
  Future<AppThemePreference> getThemePreference() async => theme;

  @override
  Future<void> setCompletedExpanded(bool value) async => expanded = value;

  @override
  Future<void> setMoveCompletedToSection(bool value) async =>
      moveCompleted = value;

  @override
  Future<void> setThemePreference(AppThemePreference value) async =>
      theme = value;
}

void main() {
  testWidgets('renders pure Cupertino Today header and adds a task',
      (tester) async {
    final repo = _EmptyRepo();
    final prefs = _StubPrefs();
    final ctrl = DailyTasksController(
      repository: repo,
      preferences: prefs,
      clock: () => DateTime(2026, 12, 26, 10, 0),
    );
    await ctrl.initialize();

    await tester.pumpWidget(DailyFocusApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsWidgets);
    expect(find.text('SATURDAY, DECEMBER 26'), findsOneWidget);
    expect(find.text('New Task'), findsOneWidget);
    expect(find.byType(CupertinoApp), findsOneWidget);

    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(CupertinoTextField), 'Review design');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    expect(find.text('Review design'), findsOneWidget);
    expect(ctrl.totalNonEmptyCount, 1);

    ctrl.dispose();
  });

  testWidgets('renders cleanly in OLED Dark mode', (tester) async {
    final repo = _EmptyRepo();
    final prefs = _StubPrefs()..theme = AppThemePreference.dark;
    final ctrl = DailyTasksController(
      repository: repo,
      preferences: prefs,
      clock: () => DateTime(2026, 12, 26, 22, 0),
    );
    await ctrl.initialize();

    await tester.pumpWidget(DailyFocusApp(controller: ctrl));
    await tester.pumpAndSettle();

    final scaffold =
        tester.widget<CupertinoPageScaffold>(find.byType(CupertinoPageScaffold));
    expect(scaffold.backgroundColor, const Color(0xFF000000));

    ctrl.dispose();
  });
}
