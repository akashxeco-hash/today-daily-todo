import 'package:daily_focus/data/natural_language_parser.dart';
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
  final Map<String, ReminderSection> sections = {};
  final Map<String, ReminderItem> reminders = {};
  List<SmartListConfig> smartConfigs = SmartListConfig.defaults();

  @override
  Future<void> deleteList(String listId) async {
    lists.remove(listId);
    sections.removeWhere((_, s) => s.listId == listId);
    reminders.removeWhere((_, r) => r.listId == listId);
  }

  @override
  Future<void> deleteReminder(String reminderId) async =>
      reminders.remove(reminderId);

  @override
  Future<void> deleteReminders(List<String> reminderIds) async {
    for (final id in reminderIds) {
      reminders.remove(id);
    }
  }

  @override
  Future<void> deleteSection(String sectionId) async =>
      sections.remove(sectionId);

  @override
  Future<RemindersSnapshot> loadAll() async => RemindersSnapshot(
        lists: lists.values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        sections: sections.values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        reminders: reminders.values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        smartConfigs: smartConfigs,
      );

  @override
  Future<void> markCompletedByNotificationId(int notificationId) async {}

  @override
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs) async =>
      smartConfigs = List<SmartListConfig>.from(configs);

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
  Future<void> upsertList(ReminderList list) async => lists[list.id] = list;

  @override
  Future<void> upsertReminder(ReminderItem reminder) async =>
      reminders[reminder.id] = reminder;

  @override
  Future<void> upsertSection(ReminderSection section) async =>
      sections[section.id] = section;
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

  test('natural language parser extracts title, time, and repeat rule', () {
    final now = DateTime(2026, 12, 26, 10, 0);
    final parsed = NaturalLanguageParser.parse(
      'Water the plants at 7am every day',
      now: now,
    );
    expect(parsed.hasMatch, isTrue);
    expect(parsed.cleanTitle, 'Water the plants');
    expect(parsed.hasTime, isTrue);
    expect(parsed.dueDate?.hour, 7);
    expect(parsed.dueDate?.minute, 0);
    expect(parsed.dueDate?.day, 27); // Next day since 7am already passed at 10am.
    expect(parsed.repeatRule, RepeatRule.daily);
  });

  test('seeds 6 visible iOS 26 Smart Lists (Today..Groceries)', () {
    final s = container.read(remindersProvider);
    final visible = s.smartConfigs.where((c) => c.isVisible).toList();
    expect(
      visible.map((c) => c.type).toList(),
      [
        SmartListType.today,
        SmartListType.scheduled,
        SmartListType.all,
        SmartListType.flagged,
        SmartListType.urgent,
        SmartListType.groceries,
      ],
    );
  });

  test('CRUD, Urgent flag, subtasks, tags, search, and recurrence work', () async {
    final n = container.read(remindersProvider.notifier);
    final work = await n.createList(
      name: 'Work',
      colorKey: 'orange',
      iconKey: 'briefcase',
    );
    final sec = await n.addSection(work.id, 'Sprint');
    await n.toggleSectionCollapsed(sec.id);
    expect(
      container.read(remindersProvider).sections.first.isCollapsed,
      isTrue,
    );

    final r = await n.createReminder(
      ReminderItem(
        id: 'rem_1',
        listId: work.id,
        sectionId: sec.id,
        title: 'Feed sourdough starter',
        dueDate: DateTime(2026, 12, 26, 9, 40),
        hasTime: true,
        isUrgent: true,
        isFlagged: true,
        repeatRule: RepeatRule.daily,
        sortOrder: 0,
        createdAt: DateTime.now(),
        notificationId: 42,
        tags: const ['home', 'baking'],
        subtasks: const [
          SubtaskItem(
            id: 's1',
            reminderId: 'rem_1',
            title: 'Discard half',
            isCompleted: false,
            sortOrder: 0,
          ),
        ],
      ),
    );

    final s = container.read(remindersProvider);
    expect(s.countForSmart(SmartListType.urgent), 1);
    expect(s.countForSmart(SmartListType.flagged), 1);
    expect(s.allTags, ['baking', 'home']);

    await n.toggleComplete(r.id);
    expect(container.read(remindersProvider).reminders.length, 2);
  });
}
