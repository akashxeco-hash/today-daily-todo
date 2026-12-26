import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:daily_focus/data/reminders_database.dart';
import 'package:daily_focus/main.dart';
import 'package:daily_focus/models/reminder_item.dart';
import 'package:daily_focus/models/reminder_list.dart';
import 'package:daily_focus/models/smart_list_config.dart';
import 'package:daily_focus/providers/reminders_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubRepo implements RemindersRepository {
  final List<ReminderList> _lists = [
    const ReminderList(
      id: RemindersDatabase.defaultListId,
      name: 'Reminders',
      colorKey: 'blue',
      iconKey: 'list',
      sortOrder: 0,
      isDefault: true,
    ),
  ];
  final List<ReminderSection> _sections = [];
  final List<ReminderItem> _reminders = [];
  List<SmartListConfig> _configs = SmartListConfig.defaults();

  @override
  Future<void> deleteList(String listId) async {}

  @override
  Future<void> deleteReminder(String reminderId) async =>
      _reminders.removeWhere((r) => r.id == reminderId);

  @override
  Future<void> deleteReminders(List<String> reminderIds) async {}

  @override
  Future<void> deleteSection(String sectionId) async {}

  @override
  Future<RemindersSnapshot> loadAll() async => RemindersSnapshot(
        lists: List.of(_lists),
        sections: List.of(_sections),
        reminders: List.of(_reminders),
        smartConfigs: List.of(_configs),
      );

  @override
  Future<void> markCompletedByNotificationId(int notificationId) async {}

  @override
  Future<void> saveSmartListConfigs(List<SmartListConfig> configs) async =>
      _configs = configs;

  @override
  Future<void> updateListOrders(List<ReminderList> lists) async {}

  @override
  Future<void> updateReminderOrders(List<ReminderItem> reminders) async {}

  @override
  Future<void> upsertList(ReminderList list) async => _lists.add(list);

  @override
  Future<void> upsertReminder(ReminderItem reminder) async =>
      _reminders.add(reminder);

  @override
  Future<void> upsertSection(ReminderSection section) async =>
      _sections.add(section);
}

void main() {
  testWidgets('Home Dashboard renders iOS 26 gradient grid & Today sections',
      (tester) async {
    final repo = _StubRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remindersRepositoryProvider.overrideWithValue(repo),
          notificationsEnabledProvider.overrideWithValue(false),
        ],
        child: const AppleRemindersApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoApp), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Flagged'), findsOneWidget);
    expect(find.text('Urgent'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('My Lists'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Afternoon'), findsOneWidget);
    expect(find.text('Tonight'), findsOneWidget);
  });

  testWidgets('renders OLED Black canvas in Dark Mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final repo = _StubRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remindersRepositoryProvider.overrideWithValue(repo),
          notificationsEnabledProvider.overrideWithValue(false),
        ],
        child: const AppleRemindersApp(),
      ),
    );
    await tester.pumpAndSettle();

    final scaffold =
        tester.widget<CupertinoPageScaffold>(find.byType(CupertinoPageScaffold));
    expect(scaffold.backgroundColor, const Color(0xFF000000));
  });
}
