import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/date_utils.dart';
import '../data/preferences_store.dart';
import '../data/task_database.dart';
import '../models/task_item.dart';

/// Central state controller managing Today's tasks, Yesterday's archive,
/// automatic midnight rollover, optimistic persistence, drag-and-drop ordering,
/// vertical keyboard entry flow, and undo recovery.
class DailyTasksController extends ChangeNotifier {
  DailyTasksController({
    TaskRepository? repository,
    PreferencesRepository? preferences,
    DateTime Function()? clock,
  })  : _repo = repository ?? TaskDatabase.instance,
        _prefs = preferences ?? PreferencesStore(),
        _clock = clock ?? DateTime.now;

  final TaskRepository _repo;
  final PreferencesRepository _prefs;
  final DateTime Function() _clock;

  final math.Random _random = math.Random.secure();
  final Map<String, Timer> _titleDebounceTimers = {};
  final Map<String, Timer> _glideTimers = {};
  final Set<String> _justCompletedIds = {};
  final Set<String> _draftIds = {};

  Timer? _midnightTimer;
  Timer? _undoTimer;

  bool _isLoaded = false;
  bool _moveCompletedToSection = true;
  bool _completedExpanded = true;
  AppThemePreference _themePreference = AppThemePreference.system;

  String _todayKey = '';
  DateTime _todayDate = DateTime.now();
  String _yesterdayKey = '';
  List<TaskItem> _todayTasks = [];
  List<TaskItem> _yesterdayTasks = [];
  List<String> _recentDateKeys = [];

  String? _editingTaskId;
  int _focusRequestToken = 0;

  TaskItem? _lastDeletedTask;
  int _toastToken = 0;

  // --- Public getters ---

  bool get isLoaded => _isLoaded;
  bool get moveCompletedToSection => _moveCompletedToSection;
  bool get completedExpanded => _completedExpanded;
  AppThemePreference get themePreference => _themePreference;

  String get todayKey => _todayKey;
  DateTime get todayDate => _todayDate;
  String get yesterdayKey => _yesterdayKey;
  String get formattedEyebrowDate => DateKeyUtils.fullDayAndDate(_todayDate);
  String get formattedYesterdayShort =>
      DateKeyUtils.shortDayAndDate(DateKeyUtils.parseKey(_yesterdayKey));

  String? get editingTaskId => _editingTaskId;
  int get focusRequestToken => _focusRequestToken;

  TaskItem? get lastDeletedTask => _lastDeletedTask;
  int get toastToken => _toastToken;

  List<String> get recentDateKeys => List.unmodifiable(_recentDateKeys);

  /// Active rows shown inside the main white/dark squircle task card.
  List<TaskItem> get activeTasks {
    if (!_moveCompletedToSection) {
      return List.unmodifiable(_todayTasks);
    }
    return List.unmodifiable(
      _todayTasks.where(
        (t) => !t.isCompleted || _justCompletedIds.contains(t.id),
      ),
    );
  }

  /// Completed rows tucked inside the collapsible Completed card.
  List<TaskItem> get completedTasks {
    if (!_moveCompletedToSection) {
      return const [];
    }
    final items = _todayTasks
        .where((t) => t.isCompleted && !_justCompletedIds.contains(t.id))
        .toList()
      ..sort((a, b) {
        final aTime = a.completedAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.completedAt?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
    return List.unmodifiable(items);
  }

  List<TaskItem> get allTodayTasks => List.unmodifiable(_todayTasks);
  List<TaskItem> get yesterdayTasks => List.unmodifiable(_yesterdayTasks);

  int get yesterdayIncompleteCount =>
      _yesterdayTasks.where((t) => !t.isCompleted).length;

  int get totalNonEmptyCount =>
      _todayTasks.where((t) => t.title.trim().isNotEmpty).length;

  int get completedNonEmptyCount => _todayTasks
      .where((t) => t.isCompleted && t.title.trim().isNotEmpty)
      .length;

  bool isDraft(String id) => _draftIds.contains(id);

  // --- Lifecycle ---

  Future<void> initialize() async {
    final now = _clock();
    _syncDateFields(now);

    final results = await Future.wait([
      _prefs.getMoveCompletedToSection(),
      _prefs.getCompletedExpanded(),
      _prefs.getThemePreference(),
    ]);

    _moveCompletedToSection = results[0] as bool;
    _completedExpanded = results[1] as bool;
    _themePreference = results[2] as AppThemePreference;

    await _loadTasksForCurrentDate();
    _isLoaded = true;
    _scheduleMidnightRollover();
    notifyListeners();
  }

  void _syncDateFields(DateTime now) {
    _todayDate = DateTime(now.year, now.month, now.day);
    _todayKey = DateKeyUtils.keyFor(_todayDate);
    _yesterdayKey = DateKeyUtils.yesterdayKey(_todayDate);
  }

  Future<void> _loadTasksForCurrentDate() async {
    final today = await _repo.fetchTasksForDate(_todayKey);
    final yesterday = await _repo.fetchTasksForDate(_yesterdayKey);
    final recent = await _repo.fetchRecentDateKeys(excludeKey: _todayKey);

    // Strip any orphaned empty drafts persisted abnormally.
    _todayTasks = today.where((t) => t.title.trim().isNotEmpty).toList();
    _yesterdayTasks =
        yesterday.where((t) => t.title.trim().isNotEmpty).toList();
    _recentDateKeys = recent;
  }

  void _scheduleMidnightRollover() {
    _midnightTimer?.cancel();
    final wait = DateKeyUtils.durationUntilNextMidnight(_clock());
    _midnightTimer = Timer(wait, () {
      unawaited(checkForNewDay());
    });
  }

  /// Checks whether the local calendar day has rolled past midnight. If so,
  /// opens a brand-new fresh slate for Today while keeping previous days in history.
  Future<void> checkForNewDay() async {
    final now = _clock();
    final nextTodayKey = DateKeyUtils.todayKey(now);
    if (nextTodayKey == _todayKey) {
      _scheduleMidnightRollover();
      return;
    }

    await flushPendingEdits();
    _clearTransientTimers();
    _syncDateFields(now);
    _editingTaskId = null;
    _justCompletedIds.clear();
    _draftIds.clear();
    _lastDeletedTask = null;

    await _loadTasksForCurrentDate();
    _scheduleMidnightRollover();
    notifyListeners();
  }

  /// Loads any past date's tasks for the history sheet archive switcher.
  Future<List<TaskItem>> fetchTasksForDate(String dateKey) async {
    final tasks = await _repo.fetchTasksForDate(dateKey);
    return tasks.where((t) => t.title.trim().isNotEmpty).toList();
  }

  // --- Task Creation & Inline Vertical Editing ---

  /// Creates a blank task line and requests immediate keyboard focus.
  /// If an empty draft already exists, simply focuses it to keep entry clean.
  TaskItem startNewTask({String? afterTaskId}) {
    final existingEmpty = _todayTasks
        .where((t) => _draftIds.contains(t.id) && t.title.trim().isEmpty)
        .toList();

    if (existingEmpty.isNotEmpty) {
      final reuse = existingEmpty.last;
      if (afterTaskId == null || _editingTaskId == reuse.id) {
        _editingTaskId = reuse.id;
        _focusRequestToken++;
        notifyListeners();
        return reuse;
      }
      // Remove the stray empty draft before inserting right after `afterTaskId`.
      _todayTasks = _todayTasks.where((t) => t.id != reuse.id).toList();
      _draftIds.remove(reuse.id);
    }

    final now = _clock();
    final id = _generateId(now);
    int insertIndex = _todayTasks.length;

    if (afterTaskId != null) {
      final anchorIndex = _todayTasks.indexWhere((t) => t.id == afterTaskId);
      if (anchorIndex != -1) {
        insertIndex = anchorIndex + 1;
      }
    } else if (_moveCompletedToSection) {
      final firstCompleted = _todayTasks.indexWhere(
        (t) => t.isCompleted && !_justCompletedIds.contains(t.id),
      );
      if (firstCompleted != -1) {
        insertIndex = firstCompleted;
      }
    }

    final newTask = TaskItem(
      id: id,
      dateKey: _todayKey,
      title: '',
      isCompleted: false,
      sortOrder: insertIndex,
      createdAt: now,
    );

    final updated = List<TaskItem>.from(_todayTasks)
      ..insert(insertIndex, newTask);
    _todayTasks = _renormalizeOrders(updated);
    _draftIds.add(id);
    _editingTaskId = id;
    _focusRequestToken++;
    notifyListeners();
    return newTask;
  }

  /// Marks an existing task as actively focused.
  void focusTask(String taskId) {
    if (_editingTaskId == taskId) return;
    _editingTaskId = taskId;
    _focusRequestToken++;
    notifyListeners();
  }

  /// Live text update while the user types (debounced SQLite persistence).
  void updateTaskTitle(String id, String rawTitle) {
    final index = _todayTasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final current = _todayTasks[index];
    if (current.title == rawTitle) return;

    final updatedTask = current.copyWith(title: rawTitle);
    final updatedList = List<TaskItem>.from(_todayTasks);
    updatedList[index] = updatedTask;
    _todayTasks = updatedList;

    if (rawTitle.trim().isNotEmpty) {
      _draftIds.remove(id);
    }

    _titleDebounceTimers[id]?.cancel();
    _titleDebounceTimers[id] = Timer(const Duration(milliseconds: 220), () {
      _persistTitleIfNonEmpty(id);
    });
  }

  /// Handles Return/Enter or blur on a task row.
  /// If `createNextAfter` is true and the line has content, immediately spawns
  /// the next vertical line and keeps the keyboard smoothly open.
  Future<void> commitTask(
    String id, {
    bool createNextAfter = false,
  }) async {
    _titleDebounceTimers.remove(id)?.cancel();
    final index = _todayTasks.indexWhere((t) => t.id == id);
    if (index == -1) {
      if (_editingTaskId == id) {
        _editingTaskId = null;
        notifyListeners();
      }
      return;
    }

    final task = _todayTasks[index];
    final trimmed = task.title.trim();

    if (trimmed.isEmpty) {
      final wasDraft = _draftIds.remove(id);
      final updated = List<TaskItem>.from(_todayTasks)..removeAt(index);
      _todayTasks = _renormalizeOrders(updated);
      if (_editingTaskId == id) {
        _editingTaskId = null;
      }
      notifyListeners();
      if (!wasDraft) {
        await _repo.deleteTask(id);
      }
      return;
    }

    final committed = task.copyWith(title: trimmed);
    final updatedList = List<TaskItem>.from(_todayTasks);
    updatedList[index] = committed;
    _todayTasks = updatedList;
    _draftIds.remove(id);

    if (!createNextAfter && _editingTaskId == id) {
      _editingTaskId = null;
    }

    await _repo.upsertTask(committed);
    if (updatedList.length > 1) {
      await _repo.updateSortOrders(_todayTasks);
    }

    if (createNextAfter) {
      startNewTask(afterTaskId: id);
    } else {
      notifyListeners();
    }
  }

  /// Handles Backspace on an already-empty row: removes it and smoothly moves
  /// focus to the previous active row when available.
  Future<void> removeEmptyAndFocusPrevious(String id) async {
    final active = activeTasks;
    final pos = active.indexWhere((t) => t.id == id);
    final prevId = pos > 0 ? active[pos - 1].id : null;

    await commitTask(id, createNextAfter: false);
    if (prevId != null && _todayTasks.any((t) => t.id == prevId)) {
      _editingTaskId = prevId;
      _focusRequestToken++;
      notifyListeners();
    }
  }

  /// Writes all pending debounced titles immediately (e.g., on app pause).
  Future<void> flushPendingEdits() async {
    final pendingIds = _titleDebounceTimers.keys.toList();
    for (final id in pendingIds) {
      _titleDebounceTimers.remove(id)?.cancel();
      await _persistTitleIfNonEmpty(id);
    }
  }

  Future<void> _persistTitleIfNonEmpty(String id) async {
    final index = _todayTasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final task = _todayTasks[index];
    final trimmed = task.title.trim();
    if (trimmed.isEmpty) return;
    await _repo.upsertTask(task.copyWith(title: trimmed));
  }

  // --- Completion & Reordering ---

  Future<void> toggleCompleted(String id) async {
    final index = _todayTasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final task = _todayTasks[index];

    if (task.title.trim().isEmpty) {
      await commitTask(id);
      return;
    }

    final nextCompleted = !task.isCompleted;
    final updatedTask = task.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? _clock() : null,
      clearCompletedAt: !nextCompleted,
    );

    final updatedList = List<TaskItem>.from(_todayTasks);
    updatedList[index] = updatedTask;
    _todayTasks = updatedList;

    if (_editingTaskId == id && nextCompleted) {
      _editingTaskId = null;
    }

    _glideTimers.remove(id)?.cancel();
    if (nextCompleted && _moveCompletedToSection) {
      // Hold in place briefly so the checkmark draw & strikethrough play out
      // crisply before gliding into the collapsible Completed section.
      _justCompletedIds.add(id);
      notifyListeners();
      _glideTimers[id] = Timer(const Duration(milliseconds: 380), () {
        _justCompletedIds.remove(id);
        _glideTimers.remove(id);
        notifyListeners();
      });
    } else {
      _justCompletedIds.remove(id);
      notifyListeners();
    }

    await _repo.upsertTask(updatedTask);
  }

  Future<void> reorderActiveTasks(int oldIndex, int newIndex) async {
    final visibleActive = List<TaskItem>.from(activeTasks);
    if (oldIndex < 0 || oldIndex >= visibleActive.length) return;

    if (oldIndex == newIndex ||
        newIndex < 0 ||
        newIndex >= visibleActive.length) {
      return;
    }

    final moved = visibleActive.removeAt(oldIndex);
    visibleActive.insert(newIndex, moved);

    final activeIds = visibleActive.map((t) => t.id).toSet();
    final remaining = _todayTasks.where((t) => !activeIds.contains(t.id));

    _todayTasks = _renormalizeOrders([...visibleActive, ...remaining]);
    notifyListeners();

    final persisted = _todayTasks.where((t) => !_draftIds.contains(t.id)).toList();
    await _repo.updateSortOrders(persisted);
  }

  // --- Deletion & Undo ---

  Future<void> deleteTask(String id, {bool allowUndo = true}) async {
    final index = _todayTasks.indexWhere((t) => t.id == id);
    if (index == -1) return;

    _titleDebounceTimers.remove(id)?.cancel();
    _glideTimers.remove(id)?.cancel();
    _justCompletedIds.remove(id);

    final removed = _todayTasks[index];
    final wasDraft = _draftIds.remove(id);

    final updated = List<TaskItem>.from(_todayTasks)..removeAt(index);
    _todayTasks = _renormalizeOrders(updated);
    if (_editingTaskId == id) {
      _editingTaskId = null;
    }

    if (allowUndo && !wasDraft && removed.title.trim().isNotEmpty) {
      _setUndoTask(removed);
    }

    notifyListeners();
    if (!wasDraft) {
      await _repo.deleteTask(id);
    }
  }

  void _setUndoTask(TaskItem task) {
    _undoTimer?.cancel();
    _lastDeletedTask = task;
    _toastToken++;
    _undoTimer = Timer(const Duration(milliseconds: 4500), () {
      _lastDeletedTask = null;
      notifyListeners();
    });
  }

  void dismissUndoToast() {
    if (_lastDeletedTask == null) return;
    _undoTimer?.cancel();
    _lastDeletedTask = null;
    notifyListeners();
  }

  Future<void> undoLastDelete() async {
    final restored = _lastDeletedTask;
    if (restored == null) return;

    _undoTimer?.cancel();
    _lastDeletedTask = null;

    final updated = List<TaskItem>.from(_todayTasks);
    final insertAt = restored.sortOrder.clamp(0, updated.length);
    updated.insert(insertAt, restored);
    _todayTasks = _renormalizeOrders(updated);
    notifyListeners();

    await _repo.upsertTask(restored);
    await _repo.updateSortOrders(
      _todayTasks.where((t) => !_draftIds.contains(t.id)).toList(),
    );
  }

  Future<void> clearCompletedToday() async {
    final ids = _todayTasks
        .where((t) => t.isCompleted)
        .map((t) => t.id)
        .toList();
    if (ids.isEmpty) return;

    for (final id in ids) {
      _glideTimers.remove(id)?.cancel();
      _justCompletedIds.remove(id);
    }

    final idSet = ids.toSet();
    _todayTasks = _renormalizeOrders(
      _todayTasks.where((t) => !idSet.contains(t.id)).toList(),
    );
    notifyListeners();

    await _repo.deleteTasksByIds(ids);
  }

  // --- Carry Over from Yesterday / Archive ---

  Future<void> carryOverTaskToToday(TaskItem task) async {
    final startingOrder = _todayTasks.isEmpty
        ? 0
        : _todayTasks.map((t) => t.sortOrder).reduce(math.max) + 1;

    final movedTask = task.copyWith(
      dateKey: _todayKey,
      sortOrder: startingOrder,
      isCompleted: false,
      clearCompletedAt: true,
    );

    _yesterdayTasks = _yesterdayTasks.where((t) => t.id != task.id).toList();
    _todayTasks = _renormalizeOrders([
      ..._todayTasks,
      movedTask,
    ]);
    notifyListeners();

    await _repo.carryOverTasks([task], _todayKey, startingOrder);
    _recentDateKeys = await _repo.fetchRecentDateKeys(excludeKey: _todayKey);
    notifyListeners();
  }

  Future<void> carryOverAllIncompleteFromYesterday() async {
    final incomplete =
        _yesterdayTasks.where((t) => !t.isCompleted).toList();
    if (incomplete.isEmpty) return;

    var order = _todayTasks.isEmpty
        ? 0
        : _todayTasks.map((t) => t.sortOrder).reduce(math.max) + 1;
    final startOrder = order;

    final moved = incomplete
        .map(
          (t) => t.copyWith(
            dateKey: _todayKey,
            sortOrder: order++,
            isCompleted: false,
            clearCompletedAt: true,
          ),
        )
        .toList();

    final movedIds = incomplete.map((t) => t.id).toSet();
    _yesterdayTasks =
        _yesterdayTasks.where((t) => !movedIds.contains(t.id)).toList();
    _todayTasks = _renormalizeOrders([..._todayTasks, ...moved]);
    notifyListeners();

    await _repo.carryOverTasks(incomplete, _todayKey, startOrder);
    _recentDateKeys = await _repo.fetchRecentDateKeys(excludeKey: _todayKey);
    notifyListeners();
  }

  // --- Preferences ---

  Future<void> setMoveCompletedToSection(bool value) async {
    if (_moveCompletedToSection == value) return;
    _moveCompletedToSection = value;
    _justCompletedIds.clear();
    for (final timer in _glideTimers.values) {
      timer.cancel();
    }
    _glideTimers.clear();
    notifyListeners();
    await _prefs.setMoveCompletedToSection(value);
  }

  Future<void> toggleCompletedExpanded() async {
    _completedExpanded = !_completedExpanded;
    notifyListeners();
    await _prefs.setCompletedExpanded(_completedExpanded);
  }

  Future<void> setThemePreference(AppThemePreference value) async {
    if (_themePreference == value) return;
    _themePreference = value;
    notifyListeners();
    await _prefs.setThemePreference(value);
  }

  // --- Helpers ---

  List<TaskItem> _renormalizeOrders(List<TaskItem> tasks) {
    return [
      for (var i = 0; i < tasks.length; i++)
        tasks[i].sortOrder == i ? tasks[i] : tasks[i].copyWith(sortOrder: i),
    ];
  }

  String _generateId(DateTime now) {
    final rand = _random.nextInt(1 << 30).toRadixString(36);
    return '${now.microsecondsSinceEpoch.toRadixString(36)}_$rand';
  }

  void _clearTransientTimers() {
    for (final timer in _titleDebounceTimers.values) {
      timer.cancel();
    }
    _titleDebounceTimers.clear();
    for (final timer in _glideTimers.values) {
      timer.cancel();
    }
    _glideTimers.clear();
    _undoTimer?.cancel();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _clearTransientTimers();
    super.dispose();
  }
}
