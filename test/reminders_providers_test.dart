import 'package:daily_focus/data/reminders_database.dart';
import 'package:daily_focus/models/reminder_enums.dart';
import 'package:daily_focus/models/reminder_item.dart';
import 'package:daily_focus/models/reminder_list.dart';
import 'package:daily_focus/models/smart_list_config.dart';
import 'package:daily_focus/models/subtask_item.dart';
import 'package:daily_focus/providers/reminders_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryRemindersRepo implements RemindersRepository {
  final Map<String, ReminderList> lists = {
    RemindersDatabase.defaultListId: const ReminderList(
      id: RemindersDatabase.defaultListId,
      name: 'Reminders',
      colorKey: 'blue',
      iconKey: 'list',
      sortOrder: 0,
      isDefault: true,
    ),
  };
  final Map<String, ReminderItem> reminders = {};
  List<SmartListConfig> smartConfigs = SmartListConfig.defaults();

  @override
  Future<void> deleteList(String listId) async {
    lists.remove(listId);
    reminders.removeWhere((_, r) => r.listId == listId);
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    reminders.remove(reminderId);
  }

  @override
  Future<void> deleteReminders(List<String> reminderIds) async {
    for (final id in reminderIds) {
      reminders.remove(id);
    }
  }

  @override
  Future<RemindersSnapshot> loadAll() async => RemindersSnapshot(
        lists: lists.values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        reminders: reminders.values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        smartConfigs: smartConfigs,
      );

  @override
  Future<void> markCompletedByNotificationId(int notificationId) async {
    for (final entry in reminders.entries.toList()) {
      if (entry.value.notificationId == notificationId) {
        reminders[entry.key] = entry.value.copyWith(isCompleted: true);
      }
    }
  }

  @override
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs) async {
    smartConfigs = List<SmartListConfig>.from(configs);
  }

  @override
  Future<void> updateListOrders(List<ReminderList> updated) async {
    for (final l in updated) {
      lists[l.id] = l;
    }
  }

  @override
  Future<void> updateReminderOrders(List<ReminderItem> updated) async {
    for (final r in updated) {
      reminders[r.id] = r;
    }
  }

  @override
  Future<void> upsertList(ReminderList list) async {
    lists[list.id] = list;
  }

  @override
  Future<void> upsertReminder(ReminderItem reminder) async {
    reminders[reminder.id] = reminder;
  }
}

void main() {
  late _InMemoryRemindersRepo repo;
  late ProviderContainer container;

  setUp(() async {
    repo = _InMemoryRemindersRepo();
    container = ProviderContainer(
      overrides: [
        remindersRepositoryProvider.overrideWithValue(repo),
        notificationsEnabledProvider.overrideWithValue(false),
      ],
    );
    await container.read(remindersProvider.notifier).initialize();
  });

  tearDown(() => container.dispose());

  test('seeds default Reminders list and 5 visible Smart Lists', () {
    final s = container.read(remindersProvider);
    expect(s.lists.length, 1);
    expect(s.lists.first.name, 'Reminders');
    expect(s.smartConfigs.length, 5);
    expect(s.smartConfigs.every((c) => c.isVisible), isTrue);
  });

  test('full CRUD for custom list, reminders, subtasks, tags, priority, flag',
      () async {
    final n = container.read(remindersProvider.notifier);

    final workList = await n.createList(
      name: 'Work',
      colorKey: 'orange',
      iconKey: 'briefcase',
    );
    expect(repo.lists.containsKey(workList.id), isTrue);

    final item = await n.createReminder(
      ReminderItem(
        id: 'rem_1',
        listId: workList.id,
        title: 'Ship Apple Reminders clone',
        notes: 'Verify zero Material widgets',
        url: 'https://apple.com',
        dueDate: DateTime.now(),
        hasTime: true,
        repeatRule: RepeatRule.daily,
        priority: ReminderPriority.high,
        isFlagged: true,
        sortOrder: 0,
        createdAt: DateTime.now(),
        notificationId: 42,
        tags: const ['ios', 'work'],
        subtasks: const [
          SubtaskItem(
            id: 'sub_1',
            reminderId: 'rem_1',
            title: 'Check dark mode OLED tokens',
            isCompleted: false,
            sortOrder: 0,
          ),
        ],
      ),
    );

    final state = container.read(remindersProvider);
    expect(state.countForList(workList.id), 1);
    expect(state.countForSmart(SmartListType.today), 1);
    expect(state.countForSmart(SmartListType.scheduled), 1);
    expect(state.countForSmart(SmartListType.all), 1);
    expect(state.countForSmart(SmartListType.flagged), 1);
    expect(state.allTags, ['ios', 'work']);

    // Search matches title, notes, URL, and #tag.
    n.setSearchQuery('#ios');
    expect(container.read(remindersProvider).searchResults.length, 1);
    n.setSearchQuery('apple.com');
    expect(container.read(remindersProvider).searchResults.length, 1);

    // Completing a repeating reminder spawns the next day's occurrence.
    await n.toggleComplete(item.id);
    final afterComplete = container.read(remindersProvider);
    expect(afterComplete.countForSmart(SmartListType.completed), 1);
    expect(afterComplete.reminders.length, 2);

    // Deleting a custom list cascades its reminders.
    await n.deleteList(workList.id);
    expect(container.read(remindersProvider).lists.length, 1);
    expect(container.read(remindersProvider).reminders, isEmpty);
  });

  test('inline vertical entry chains next line on Return commit', () async {
    final n = container.read(remindersProvider.notifier);
    const target = ListViewTarget.smart(SmartListType.today);

    final first = n.startInlineReminder(target: target);
    n.updateTitleInline(first.id, 'Buy espresso beans');
    await n.commitInline(first.id, target: target, createNextAfter: true);

    final s = container.read(remindersProvider);
    expect(s.reminders.length, 2);
    expect(s.reminders.first.title, 'Buy espresso beans');
    expect(s.reminders.first.isDueToday, isTrue);
    expect(s.editingReminderId, s.reminders.last.id);
  });

  test('delete and undo restores reminder cleanly', () async {
    final n = container.read(remindersProvider.notifier);
    final created = await n.createReminder(
      ReminderItem(
        id: 'r_undo',
        listId: RemindersDatabase.defaultListId,
        title: 'Call Alex',
        sortOrder: 0,
        createdAt: DateTime.now(),
        notificationId: 99,
      ),
    );
    await n.deleteReminder(created.id);
    expect(container.read(remindersProvider).reminders, isEmpty);
    expect(container.read(remindersProvider).undo?.kind, UndoKind.delete);

    await n.undoLastAction();
    expect(container.read(remindersProvider).reminders.length, 1);
    expect(container.read(remindersProvider).reminders.first.title, 'Call Alex');
  });

  test('Smart List visibility toggle and reorder persist', () async {
    final n = container.read(remindersProvider.notifier);
    await n.toggleSmartListVisibility(SmartListType.completed);
    expect(
      container
          .read(remindersProvider)
          .smartConfigs
          .firstWhere((c) => c.type == SmartListType.completed)
          .isVisible,
      isFalse,
    );

    await n.reorderSmartLists(0, 2);
    expect(
      container.read(remindersProvider).smartConfigs[2].type,
      SmartListType.today,
    );
  });
}
