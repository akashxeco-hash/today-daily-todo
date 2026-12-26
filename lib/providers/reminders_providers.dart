import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/date_formatters.dart';
import '../data/reminders_database.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';
import '../models/reminder_list.dart';
import '../models/smart_list_config.dart';
import '../models/subtask_item.dart';
import '../services/notification_service.dart';

/// Describes which view a ListDetailScreen is displaying.
@immutable
class ListViewTarget {
  const ListViewTarget.smart(this.smartType)
      : customListId = null,
        tagName = null;

  const ListViewTarget.custom(this.customListId)
      : smartType = null,
        tagName = null;

  const ListViewTarget.tag(this.tagName)
      : smartType = null,
        customListId = null;

  final SmartListType? smartType;
  final String? customListId;
  final String? tagName;

  bool get isCustom => customListId != null;
  bool get isSmart => smartType != null;
  bool get isTag => tagName != null;

  @override
  bool operator ==(Object other) {
    return other is ListViewTarget &&
        other.smartType == smartType &&
        other.customListId == customListId &&
        other.tagName == tagName;
  }

  @override
  int get hashCode => Object.hash(smartType, customListId, tagName);
}

enum UndoKind { delete, complete }

@immutable
class UndoState {
  const UndoState({
    required this.kind,
    required this.item,
    required this.message,
    required this.token,
  });

  final UndoKind kind;
  final ReminderItem item;
  final String message;
  final int token;
}

@immutable
class RemindersState {
  const RemindersState({
    this.isLoaded = false,
    this.lists = const [],
    this.sections = const [],
    this.reminders = const [],
    this.smartConfigs = const [],
    this.searchQuery = '',
    this.editingReminderId,
    this.focusToken = 0,
    this.pendingCompleteIds = const {},
    this.draftIds = const {},
    this.smartShowCompleted = const {},
    this.smartSortOptions = const {},
    this.undo,
  });

  final bool isLoaded;
  final List<ReminderList> lists;
  final List<ReminderSection> sections;
  final List<ReminderItem> reminders;
  final List<SmartListConfig> smartConfigs;
  final String searchQuery;
  final String? editingReminderId;
  final int focusToken;
  final Set<String> pendingCompleteIds;
  final Set<String> draftIds;
  final Map<String, bool> smartShowCompleted;
  final Map<String, SortOption> smartSortOptions;
  final UndoState? undo;

  RemindersState copyWith({
    bool? isLoaded,
    List<ReminderList>? lists,
    List<ReminderSection>? sections,
    List<ReminderItem>? reminders,
    List<SmartListConfig>? smartConfigs,
    String? searchQuery,
    String? editingReminderId,
    bool clearEditingId = false,
    int? focusToken,
    Set<String>? pendingCompleteIds,
    Set<String>? draftIds,
    Map<String, bool>? smartShowCompleted,
    Map<String, SortOption>? smartSortOptions,
    UndoState? undo,
    bool clearUndo = false,
  }) {
    return RemindersState(
      isLoaded: isLoaded ?? this.isLoaded,
      lists: lists ?? this.lists,
      sections: sections ?? this.sections,
      reminders: reminders ?? this.reminders,
      smartConfigs: smartConfigs ?? this.smartConfigs,
      searchQuery: searchQuery ?? this.searchQuery,
      editingReminderId:
          clearEditingId ? null : (editingReminderId ?? this.editingReminderId),
      focusToken: focusToken ?? this.focusToken,
      pendingCompleteIds: pendingCompleteIds ?? this.pendingCompleteIds,
      draftIds: draftIds ?? this.draftIds,
      smartShowCompleted: smartShowCompleted ?? this.smartShowCompleted,
      smartSortOptions: smartSortOptions ?? this.smartSortOptions,
      undo: clearUndo ? null : (undo ?? this.undo),
    );
  }

  ReminderList? listById(String id) {
    for (final l in lists) {
      if (l.id == id) return l;
    }
    return null;
  }

  ReminderList? get groceriesList {
    for (final l in lists) {
      if (l.isGroceries) return l;
    }
    return null;
  }

  List<ReminderSection> sectionsForList(String listId) {
    final s = sections.where((sec) => sec.listId == listId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return s;
  }

  ReminderList get defaultList => lists.firstWhere(
        (l) => l.isDefault,
        orElse: () => lists.isNotEmpty
            ? lists.first
            : const ReminderList(
                id: RemindersDatabase.defaultListId,
                name: 'Reminders',
                colorKey: 'blue',
                iconKey: 'list',
                sortOrder: 0,
                isDefault: true,
              ),
      );

  List<String> get allTags {
    final set = <String>{};
    for (final r in reminders) {
      if (draftIds.contains(r.id)) continue;
      for (final t in r.tags) {
        final clean = t.trim().toLowerCase();
        if (clean.isNotEmpty) set.add(clean);
      }
    }
    return set.toList()..sort();
  }

  int countForSmart(SmartListType type) {
    return reminders.where((r) {
      if (draftIds.contains(r.id) || r.title.trim().isEmpty) return false;
      return switch (type) {
        SmartListType.today => !r.isCompleted && (r.isDueToday || r.isOverdue),
        SmartListType.scheduled => !r.isCompleted && r.dueDate != null,
        SmartListType.all => !r.isCompleted,
        SmartListType.flagged => !r.isCompleted && r.isFlagged,
        SmartListType.urgent => !r.isCompleted && r.isUrgent,
        SmartListType.groceries =>
          !r.isCompleted && (listById(r.listId)?.isGroceries ?? false),
        SmartListType.completed => r.isCompleted,
      };
    }).length;
  }

  int countForList(String listId) {
    return reminders
        .where(
          (r) =>
              r.listId == listId &&
              !r.isCompleted &&
              !draftIds.contains(r.id) &&
              r.title.trim().isNotEmpty,
        )
        .length;
  }

  bool showCompletedFor(ListViewTarget target) {
    if (target.isCustom) {
      return listById(target.customListId!)?.showCompleted ?? false;
    }
    if (target.smartType == SmartListType.completed) return true;
    final key =
        target.isSmart ? 'smart_${target.smartType!.name}' : 'tag_${target.tagName}';
    return smartShowCompleted[key] ?? false;
  }

  SortOption sortOptionFor(ListViewTarget target) {
    if (target.isCustom) {
      return listById(target.customListId!)?.sortOption ?? SortOption.manual;
    }
    final key =
        target.isSmart ? 'smart_${target.smartType!.name}' : 'tag_${target.tagName}';
    return smartSortOptions[key] ?? SortOption.manual;
  }

  List<ReminderItem> remindersForTarget(ListViewTarget target) {
    final showDone = showCompletedFor(target);
    final sortOpt = sortOptionFor(target);

    final filtered = reminders.where((r) {
      final isPending = pendingCompleteIds.contains(r.id);

      final matchesScope = switch (target) {
        ListViewTarget(smartType: SmartListType.today) =>
          r.isDueToday || r.isOverdue || (draftIds.contains(r.id) && r.isDueToday),
        ListViewTarget(smartType: SmartListType.scheduled) => r.dueDate != null,
        ListViewTarget(smartType: SmartListType.all) => true,
        ListViewTarget(smartType: SmartListType.flagged) => r.isFlagged,
        ListViewTarget(smartType: SmartListType.urgent) => r.isUrgent,
        ListViewTarget(smartType: SmartListType.groceries) =>
          listById(r.listId)?.isGroceries ?? false,
        ListViewTarget(smartType: SmartListType.completed) => r.isCompleted,
        ListViewTarget(customListId: final id?) => r.listId == id,
        ListViewTarget(tagName: final tag?) => r.tags.contains(tag.toLowerCase()),
        _ => true,
      };

      if (!matchesScope) return false;
      if (target.smartType == SmartListType.completed) return r.isCompleted;
      if (!showDone && r.isCompleted && !isPending) return false;
      return true;
    }).toList();

    return _applySort(filtered, sortOpt);
  }

  List<ReminderItem> get searchResults {
    final q = searchQuery.trim().toLowerCase().replaceAll('#', '');
    if (q.isEmpty) return const [];
    final hits = reminders.where((r) {
      if (draftIds.contains(r.id) && r.title.trim().isEmpty) return false;
      if (r.title.toLowerCase().contains(q)) return true;
      if (r.notes.toLowerCase().contains(q)) return true;
      if (r.url.toLowerCase().contains(q)) return true;
      if (r.tags.any((t) => t.toLowerCase().contains(q))) return true;
      return false;
    }).toList();
    hits.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      return (a.dueDate?.millisecondsSinceEpoch ?? 1 << 50)
          .compareTo(b.dueDate?.millisecondsSinceEpoch ?? 1 << 50);
    });
    return hits;
  }

  List<ReminderItem> _applySort(List<ReminderItem> items, SortOption option) {
    final sorted = List<ReminderItem>.from(items);
    sorted.sort((a, b) {
      if (draftIds.contains(a.id) && !draftIds.contains(b.id)) return 1;
      if (!draftIds.contains(a.id) && draftIds.contains(b.id)) return -1;

      switch (option) {
        case SortOption.manual:
          final orderCmp = a.sortOrder.compareTo(b.sortOrder);
          if (orderCmp != 0) return orderCmp;
          return a.createdAt.compareTo(b.createdAt);
        case SortOption.dueDate:
          final aDue = a.dueDate?.millisecondsSinceEpoch ?? (1 << 52);
          final bDue = b.dueDate?.millisecondsSinceEpoch ?? (1 << 52);
          final cmp = aDue.compareTo(bDue);
          return cmp != 0 ? cmp : a.sortOrder.compareTo(b.sortOrder);
        case SortOption.creationDate:
          return b.createdAt.compareTo(a.createdAt);
        case SortOption.priority:
          final cmp = b.priority.value.compareTo(a.priority.value);
          return cmp != 0 ? cmp : a.sortOrder.compareTo(b.sortOrder);
        case SortOption.title:
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
    });
    return sorted;
  }
}

final remindersRepositoryProvider = Provider<RemindersRepository>((ref) {
  return RemindersDatabase.instance;
});

final notificationsEnabledProvider = Provider<bool>((ref) => true);

final remindersProvider =
    NotifierProvider<RemindersNotifier, RemindersState>(RemindersNotifier.new);

class RemindersNotifier extends Notifier<RemindersState> {
  static const _uuid = Uuid();

  final Map<String, Timer> _titleDebounce = {};
  final Map<String, Timer> _completeGraceTimers = {};
  Timer? _undoTimer;
  StreamSubscription<String>? _notifCompleteSub;
  int _undoCounter = 0;

  RemindersRepository get _repo => ref.read(remindersRepositoryProvider);
  bool get _notify => ref.read(notificationsEnabledProvider);

  @override
  RemindersState build() {
    ref.onDispose(() {
      for (final t in _titleDebounce.values) {
        t.cancel();
      }
      for (final t in _completeGraceTimers.values) {
        t.cancel();
      }
      _undoTimer?.cancel();
      _notifCompleteSub?.cancel();
    });
    return const RemindersState();
  }

  Future<void> initialize() async {
    final snapshot = await _repo.loadAll();
    state = state.copyWith(
      isLoaded: true,
      lists: snapshot.lists,
      sections: snapshot.sections,
      reminders: snapshot.reminders,
      smartConfigs: snapshot.smartConfigs,
    );

    if (_notify) {
      await NotificationService.instance.initialize();
      _notifCompleteSub?.cancel();
      _notifCompleteSub =
          NotificationService.instance.onReminderCompleted.listen((id) {
        toggleComplete(id, forceComplete: true);
      });
      await NotificationService.instance.rescheduleAll(
        snapshot.reminders,
        {for (final l in snapshot.lists) l.id: l.name},
      );
    }
  }

  Future<void> reloadFromDatabase() async {
    final snapshot = await _repo.loadAll();
    state = state.copyWith(
      lists: snapshot.lists,
      sections: snapshot.sections,
      reminders: snapshot.reminders,
      smartConfigs: snapshot.smartConfigs,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  // --- Sections ---

  Future<void> toggleSectionCollapsed(String sectionId) async {
    final updated = state.sections.map((s) {
      return s.id == sectionId ? s.copyWith(isCollapsed: !s.isCollapsed) : s;
    }).toList();
    state = state.copyWith(sections: updated);
    final changed = updated.firstWhere((s) => s.id == sectionId);
    await _repo.upsertSection(changed);
  }

  Future<ReminderSection> addSection(String listId, String name) async {
    final existing = state.sectionsForList(listId);
    final section = ReminderSection(
      id: _uuid.v4(),
      listId: listId,
      name: name.trim().isEmpty ? 'Untitled Section' : name.trim(),
      sortOrder: existing.length,
    );
    state = state.copyWith(sections: [...state.sections, section]);
    await _repo.upsertSection(section);
    return section;
  }

  // --- Smart Lists ---

  Future<void> toggleSmartListVisibility(SmartListType type) async {
    final updated = state.smartConfigs.map((cfg) {
      return cfg.type == type ? cfg.copyWith(isVisible: !cfg.isVisible) : cfg;
    }).toList();
    state = state.copyWith(smartConfigs: updated);
    await _repo.saveSmartListConfigs(updated);
  }

  Future<void> reorderSmartLists(int oldIndex, int newIndex) async {
    final list = List<SmartListConfig>.from(state.smartConfigs);
    if (oldIndex < 0 ||
        oldIndex >= list.length ||
        newIndex < 0 ||
        newIndex >= list.length ||
        oldIndex == newIndex) {
      return;
    }
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    final normalized = [
      for (var i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i),
    ];
    state = state.copyWith(smartConfigs: normalized);
    await _repo.saveSmartListConfigs(normalized);
  }

  // --- Lists CRUD ---

  Future<ReminderList> createList({
    required String name,
    required String colorKey,
    required String iconKey,
  }) async {
    final trimmed = name.trim().isEmpty ? 'New List' : name.trim();
    final newList = ReminderList(
      id: _uuid.v4(),
      name: trimmed,
      colorKey: colorKey,
      iconKey: iconKey,
      sortOrder: state.lists.length,
    );
    state = state.copyWith(lists: [...state.lists, newList]);
    await _repo.upsertList(newList);
    return newList;
  }

  Future<void> updateList(ReminderList list) async {
    final updated = state.lists.map((l) => l.id == list.id ? list : l).toList();
    state = state.copyWith(lists: updated);
    await _repo.upsertList(list);
  }

  Future<void> toggleListViewMode(String listId) async {
    final list = state.listById(listId);
    if (list == null) return;
    final nextMode = list.viewMode == ListViewMode.list
        ? ListViewMode.columns
        : ListViewMode.list;
    await updateList(list.copyWith(viewMode: nextMode));
  }

  Future<void> deleteList(String listId) async {
    final target = state.listById(listId);
    if (target == null || target.isDefault) return;

    final affected = state.reminders.where((r) => r.listId == listId).toList();
    if (_notify) {
      for (final r in affected) {
        unawaited(NotificationService.instance.cancelReminder(r.notificationId));
      }
    }

    state = state.copyWith(
      lists: state.lists.where((l) => l.id != listId).toList(),
      sections: state.sections.where((s) => s.listId != listId).toList(),
      reminders: state.reminders.where((r) => r.listId != listId).toList(),
    );
    await _repo.deleteList(listId);
  }

  Future<void> reorderLists(int oldIndex, int newIndex) async {
    final list = List<ReminderList>.from(state.lists);
    if (oldIndex < 0 ||
        oldIndex >= list.length ||
        newIndex < 0 ||
        newIndex >= list.length ||
        oldIndex == newIndex) {
      return;
    }
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    final normalized = [
      for (var i = 0; i < list.length; i++) list[i].copyWith(sortOrder: i),
    ];
    state = state.copyWith(lists: normalized);
    await _repo.updateListOrders(normalized);
  }

  Future<void> toggleShowCompleted(ListViewTarget target) async {
    if (target.isCustom) {
      final list = state.listById(target.customListId!);
      if (list == null) return;
      await updateList(list.copyWith(showCompleted: !list.showCompleted));
    } else {
      final key = target.isSmart
          ? 'smart_${target.smartType!.name}'
          : 'tag_${target.tagName}';
      final next = Map<String, bool>.from(state.smartShowCompleted);
      next[key] = !(next[key] ?? false);
      state = state.copyWith(smartShowCompleted: next);
    }
  }

  Future<void> setSortOption(ListViewTarget target, SortOption option) async {
    if (target.isCustom) {
      final list = state.listById(target.customListId!);
      if (list == null) return;
      await updateList(list.copyWith(sortOption: option));
    } else {
      final key = target.isSmart
          ? 'smart_${target.smartType!.name}'
          : 'tag_${target.tagName}';
      final next = Map<String, SortOption>.from(state.smartSortOptions);
      next[key] = option;
      state = state.copyWith(smartSortOptions: next);
    }
  }

  // --- Inline Vertical Reminder Entry ---

  ReminderItem startInlineReminder({
    required ListViewTarget target,
    String? afterReminderId,
    DateTime? forcedDueDate,
    bool forcedHasTime = false,
    String? forcedSectionId,
    bool forcedUrgent = false,
  }) {
    final existingDraft = state.reminders.where(
      (r) => state.draftIds.contains(r.id) && r.title.trim().isEmpty,
    );
    if (existingDraft.isNotEmpty) {
      final reuse = existingDraft.last;
      if (afterReminderId == null || state.editingReminderId == reuse.id) {
        state = state.copyWith(
          editingReminderId: reuse.id,
          focusToken: state.focusToken + 1,
        );
        return reuse;
      }
      final nextDrafts = Set<String>.from(state.draftIds)..remove(reuse.id);
      state = state.copyWith(
        reminders: state.reminders.where((r) => r.id != reuse.id).toList(),
        draftIds: nextDrafts,
      );
    }

    final now = DateTime.now();
    final targetListId = target.customListId ??
        (target.smartType == SmartListType.groceries
            ? (state.groceriesList?.id ?? state.defaultList.id)
            : state.defaultList.id);

    DateTime? dueDate = forcedDueDate;
    bool hasTime = forcedHasTime;
    bool isFlagged = false;
    bool isUrgent = forcedUrgent;
    List<String> tags = const [];

    if (target.smartType == SmartListType.today && dueDate == null) {
      dueDate = DateFormatters.dateOnly(now);
    } else if (target.smartType == SmartListType.scheduled && dueDate == null) {
      dueDate = DateFormatters.dateOnly(now);
    } else if (target.smartType == SmartListType.flagged) {
      isFlagged = true;
    } else if (target.smartType == SmartListType.urgent) {
      isUrgent = true;
    } else if (target.tagName != null) {
      tags = [target.tagName!.toLowerCase()];
    }

    final id = _uuid.v4();
    final item = ReminderItem(
      id: id,
      listId: targetListId,
      sectionId: forcedSectionId,
      title: '',
      dueDate: dueDate,
      hasTime: hasTime,
      isFlagged: isFlagged,
      isUrgent: isUrgent,
      sortOrder: state.reminders.length,
      createdAt: now,
      notificationId: _generateNotificationId(),
      tags: tags,
    );

    final updated = List<ReminderItem>.from(state.reminders);
    if (afterReminderId != null) {
      final anchor = updated.indexWhere((r) => r.id == afterReminderId);
      if (anchor != -1) {
        updated.insert(anchor + 1, item);
      } else {
        updated.add(item);
      }
    } else {
      updated.add(item);
    }

    final nextDrafts = Set<String>.from(state.draftIds)..add(id);
    state = state.copyWith(
      reminders: _normalizeOrders(updated),
      draftIds: nextDrafts,
      editingReminderId: id,
      focusToken: state.focusToken + 1,
    );
    return item;
  }

  void requestFocus(String reminderId) {
    if (state.editingReminderId == reminderId) return;
    state = state.copyWith(
      editingReminderId: reminderId,
      focusToken: state.focusToken + 1,
    );
  }

  void clearFocus() {
    if (state.editingReminderId == null) return;
    state = state.copyWith(clearEditingId: true);
  }

  void updateTitleInline(String id, String title) {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final current = state.reminders[idx];
    if (current.title == title) return;

    final updated = List<ReminderItem>.from(state.reminders);
    updated[idx] = current.copyWith(title: title);
    final nextDrafts = Set<String>.from(state.draftIds);
    if (title.trim().isNotEmpty) nextDrafts.remove(id);

    state = state.copyWith(reminders: updated, draftIds: nextDrafts);

    _titleDebounce[id]?.cancel();
    _titleDebounce[id] = Timer(const Duration(milliseconds: 240), () {
      _persistIfNonEmpty(id);
    });
  }

  Future<void> commitInline(
    String id, {
    required ListViewTarget target,
    bool createNextAfter = false,
    DateTime? forcedDueDate,
    bool forcedHasTime = false,
    String? forcedSectionId,
  }) async {
    _titleDebounce.remove(id)?.cancel();
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) {
      if (state.editingReminderId == id) {
        state = state.copyWith(clearEditingId: true);
      }
      return;
    }

    final item = state.reminders[idx];
    final trimmed = item.title.trim();

    if (trimmed.isEmpty) {
      final wasDraft = state.draftIds.contains(id);
      final nextDrafts = Set<String>.from(state.draftIds)..remove(id);
      state = state.copyWith(
        reminders: state.reminders.where((r) => r.id != id).toList(),
        draftIds: nextDrafts,
        clearEditingId: state.editingReminderId == id,
      );
      if (!wasDraft) {
        if (_notify) {
          unawaited(NotificationService.instance.cancelReminder(item.notificationId));
        }
        await _repo.deleteReminder(id);
      }
      return;
    }

    final committed = item.copyWith(title: trimmed);
    final updated = List<ReminderItem>.from(state.reminders);
    updated[idx] = committed;
    final nextDrafts = Set<String>.from(state.draftIds)..remove(id);

    state = state.copyWith(
      reminders: updated,
      draftIds: nextDrafts,
      clearEditingId: !createNextAfter && state.editingReminderId == id,
    );

    await _repo.upsertReminder(committed);
    if (_notify && committed.dueDate != null) {
      unawaited(NotificationService.instance.requestPermissions());
      unawaited(
        NotificationService.instance.syncReminder(
          committed,
          listName: state.listById(committed.listId)?.name,
        ),
      );
    }

    if (createNextAfter) {
      startInlineReminder(
        target: target,
        afterReminderId: id,
        forcedDueDate: forcedDueDate,
        forcedHasTime: forcedHasTime,
        forcedSectionId: forcedSectionId,
      );
    }
  }

  Future<void> _persistIfNonEmpty(String id) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final item = state.reminders[idx];
    if (item.title.trim().isEmpty) return;
    await _repo.upsertReminder(item.copyWith(title: item.title.trim()));
  }

  // --- Full Reminder CRUD ---

  Future<ReminderItem> createReminder(ReminderItem draft) async {
    final item = draft.copyWith(
      id: draft.id.isEmpty ? _uuid.v4() : draft.id,
      title: draft.title.trim(),
      sortOrder: state.reminders.length,
      createdAt: DateTime.now(),
      notificationId: draft.notificationId == 0
          ? _generateNotificationId()
          : draft.notificationId,
    );

    state = state.copyWith(reminders: [...state.reminders, item]);
    await _repo.upsertReminder(item);

    if (_notify && item.dueDate != null) {
      unawaited(NotificationService.instance.requestPermissions());
      unawaited(
        NotificationService.instance.syncReminder(
          item,
          listName: state.listById(item.listId)?.name,
        ),
      );
    }
    return item;
  }

  Future<void> saveReminder(ReminderItem updatedItem) async {
    final idx = state.reminders.indexWhere((r) => r.id == updatedItem.id);
    final nextList = List<ReminderItem>.from(state.reminders);
    if (idx == -1) {
      nextList.add(updatedItem);
    } else {
      nextList[idx] = updatedItem;
    }
    final nextDrafts = Set<String>.from(state.draftIds)..remove(updatedItem.id);
    state = state.copyWith(reminders: nextList, draftIds: nextDrafts);

    await _repo.upsertReminder(updatedItem);
    if (_notify) {
      if (updatedItem.dueDate != null && !updatedItem.isCompleted) {
        unawaited(NotificationService.instance.requestPermissions());
      }
      unawaited(
        NotificationService.instance.syncReminder(
          updatedItem,
          listName: state.listById(updatedItem.listId)?.name,
        ),
      );
    }
  }

  Future<void> snoozeReminder(String id, {Duration by = const Duration(minutes: 9)}) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final item = state.reminders[idx];
    final nextTime = DateTime.now().add(by);
    await saveReminder(item.copyWith(dueDate: nextTime, hasTime: true));
  }

  // --- Completion (1.5s undo grace window + recurrence!) ---

  Future<void> toggleComplete(
    String id, {
    bool forceComplete = false,
  }) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final item = state.reminders[idx];

    if (item.title.trim().isEmpty) {
      await commitInline(id, target: ListViewTarget.custom(item.listId));
      return;
    }

    final nextCompleted = forceComplete ? true : !item.isCompleted;
    if (nextCompleted == item.isCompleted && forceComplete) return;

    final updated = item.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? DateTime.now() : null,
      clearCompletedAt: !nextCompleted,
    );

    final nextList = List<ReminderItem>.from(state.reminders);
    nextList[idx] = updated;

    _completeGraceTimers.remove(id)?.cancel();
    final nextPending = Set<String>.from(state.pendingCompleteIds);

    if (nextCompleted) {
      nextPending.add(id);
      _showUndo(UndoKind.complete, item, 'Completed "${_clip(item.title)}"');
      _completeGraceTimers[id] = Timer(const Duration(milliseconds: 1500), () {
        final cleared = Set<String>.from(state.pendingCompleteIds)..remove(id);
        _completeGraceTimers.remove(id);
        state = state.copyWith(pendingCompleteIds: cleared);
      });
    } else {
      nextPending.remove(id);
    }

    ReminderItem? nextOccurrence;
    if (nextCompleted &&
        item.repeatRule != RepeatRule.never &&
        item.dueDate != null) {
      final nextDate = item.repeatRule.nextOccurrence(item.dueDate!);
      if (nextDate != null) {
        nextOccurrence = item.copyWith(
          id: _uuid.v4(),
          dueDate: nextDate,
          isCompleted: false,
          clearCompletedAt: true,
          sortOrder: nextList.length,
          createdAt: DateTime.now(),
          notificationId: _generateNotificationId(),
          subtasks: item.subtasks
              .map((s) => s.copyWith(id: _uuid.v4(), isCompleted: false))
              .toList(),
        );
        nextList.add(nextOccurrence);
      }
    }

    state = state.copyWith(
      reminders: nextList,
      pendingCompleteIds: nextPending,
      clearEditingId: state.editingReminderId == id && nextCompleted,
    );

    await _repo.upsertReminder(updated);
    if (_notify) {
      unawaited(
        NotificationService.instance.syncReminder(
          updated,
          listName: state.listById(updated.listId)?.name,
        ),
      );
    }
    if (nextOccurrence != null) {
      await _repo.upsertReminder(nextOccurrence);
      if (_notify) {
        unawaited(
          NotificationService.instance.syncReminder(
            nextOccurrence,
            listName: state.listById(nextOccurrence.listId)?.name,
          ),
        );
      }
    }
  }

  Future<void> toggleFlag(String id) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final item = state.reminders[idx];
    final updated = item.copyWith(isFlagged: !item.isFlagged);
    final nextList = List<ReminderItem>.from(state.reminders);
    nextList[idx] = updated;
    state = state.copyWith(reminders: nextList);
    await _repo.upsertReminder(updated);
  }

  Future<void> toggleSubtask(String reminderId, String subtaskId) async {
    final idx = state.reminders.indexWhere((r) => r.id == reminderId);
    if (idx == -1) return;
    final item = state.reminders[idx];
    final nextSubs = item.subtasks.map((s) {
      return s.id == subtaskId ? s.copyWith(isCompleted: !s.isCompleted) : s;
    }).toList();
    await saveReminder(item.copyWith(subtasks: nextSubs));
  }

  Future<void> addSubtask(String reminderId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final idx = state.reminders.indexWhere((r) => r.id == reminderId);
    if (idx == -1) return;
    final item = state.reminders[idx];
    final sub = SubtaskItem(
      id: _uuid.v4(),
      reminderId: reminderId,
      title: trimmed,
      isCompleted: false,
      sortOrder: item.subtasks.length,
    );
    await saveReminder(item.copyWith(subtasks: [...item.subtasks, sub]));
  }

  Future<void> reorderRemindersInView(
    List<ReminderItem> visibleItems,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex < 0 ||
        oldIndex >= visibleItems.length ||
        newIndex < 0 ||
        newIndex >= visibleItems.length ||
        oldIndex == newIndex) {
      return;
    }

    final reordered = List<ReminderItem>.from(visibleItems);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    final updatedOrderMap = <String, int>{};
    final baseOrder = visibleItems
        .map((e) => e.sortOrder)
        .reduce((a, b) => a < b ? a : b);
    for (var i = 0; i < reordered.length; i++) {
      updatedOrderMap[reordered[i].id] = baseOrder + i;
    }

    final nextAll = state.reminders.map((r) {
      final newOrder = updatedOrderMap[r.id];
      return newOrder == null ? r : r.copyWith(sortOrder: newOrder);
    }).toList();

    state = state.copyWith(reminders: nextAll);
    final toPersist =
        nextAll.where((r) => updatedOrderMap.containsKey(r.id)).toList();
    await _repo.updateReminderOrders(toPersist);
  }

  Future<void> deleteReminder(String id, {bool allowUndo = true}) async {
    final idx = state.reminders.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final removed = state.reminders[idx];
    final wasDraft = state.draftIds.contains(id);

    _titleDebounce.remove(id)?.cancel();
    _completeGraceTimers.remove(id)?.cancel();
    final nextPending = Set<String>.from(state.pendingCompleteIds)..remove(id);
    final nextDrafts = Set<String>.from(state.draftIds)..remove(id);

    state = state.copyWith(
      reminders: state.reminders.where((r) => r.id != id).toList(),
      pendingCompleteIds: nextPending,
      draftIds: nextDrafts,
      clearEditingId: state.editingReminderId == id,
    );

    if (allowUndo && !wasDraft && removed.title.trim().isNotEmpty) {
      _showUndo(UndoKind.delete, removed, 'Deleted "${_clip(removed.title)}"');
    }

    if (!wasDraft) {
      if (_notify) {
        unawaited(
          NotificationService.instance.cancelReminder(removed.notificationId),
        );
      }
      await _repo.deleteReminder(id);
    }
  }

  Future<void> batchComplete(Set<String> ids) async {
    for (final id in ids) {
      await toggleComplete(id, forceComplete: true);
    }
  }

  Future<void> batchFlag(Set<String> ids, bool flagged) async {
    final next = state.reminders.map((r) {
      return ids.contains(r.id) ? r.copyWith(isFlagged: flagged) : r;
    }).toList();
    state = state.copyWith(reminders: next);
    for (final r in next.where((r) => ids.contains(r.id))) {
      await _repo.upsertReminder(r);
    }
  }

  Future<void> batchMoveToList(Set<String> ids, String listId) async {
    final next = state.reminders.map((r) {
      return ids.contains(r.id) ? r.copyWith(listId: listId) : r;
    }).toList();
    state = state.copyWith(reminders: next);
    for (final r in next.where((r) => ids.contains(r.id))) {
      await _repo.upsertReminder(r);
    }
  }

  Future<void> batchDelete(Set<String> ids) async {
    if (ids.isEmpty) return;
    final list = ids.toList();
    if (_notify) {
      for (final r in state.reminders.where((r) => ids.contains(r.id))) {
        unawaited(NotificationService.instance.cancelReminder(r.notificationId));
      }
    }
    state = state.copyWith(
      reminders: state.reminders.where((r) => !ids.contains(r.id)).toList(),
    );
    await _repo.deleteReminders(list);
  }

  void _showUndo(UndoKind kind, ReminderItem snapshot, String message) {
    _undoTimer?.cancel();
    _undoCounter++;
    state = state.copyWith(
      undo: UndoState(
        kind: kind,
        item: snapshot,
        message: message,
        token: _undoCounter,
      ),
    );
    _undoTimer = Timer(const Duration(milliseconds: 3500), () {
      state = state.copyWith(clearUndo: true);
    });
  }

  Future<void> undoLastAction() async {
    final undo = state.undo;
    if (undo == null) return;
    _undoTimer?.cancel();
    _completeGraceTimers.remove(undo.item.id)?.cancel();

    final nextPending = Set<String>.from(state.pendingCompleteIds)
      ..remove(undo.item.id);
    state = state.copyWith(clearUndo: true, pendingCompleteIds: nextPending);

    await saveReminder(undo.item);
  }

  void dismissUndo() {
    _undoTimer?.cancel();
    state = state.copyWith(clearUndo: true);
  }

  List<ReminderItem> _normalizeOrders(List<ReminderItem> items) => [
        for (var i = 0; i < items.length; i++)
          items[i].sortOrder == i ? items[i] : items[i].copyWith(sortOrder: i),
      ];

  int _generateNotificationId() {
    return DateTime.now().microsecondsSinceEpoch.remainder(1 << 30);
  }

  String _clip(String text) =>
      text.length > 22 ? '${text.substring(0, 22)}…' : text;
}
