import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/reminders_database.dart';
import '../models/reminder_enums.dart';
import '../models/reminder_item.dart';

const String _completeActionId = 'mark_completed';
const String _channelId = 'reminders_due_channel';
const String _channelName = 'Scheduled Reminders';

/// Top-level background entry point invoked when a user taps "Mark as Completed"
/// directly from an Android notification while the app is suspended or killed.
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  if (response.actionId == _completeActionId && response.id != null) {
    await RemindersDatabase.instance.markCompletedByNotificationId(response.id!);
  }
}

/// Manages local Android scheduled notifications with timezone accuracy,
/// runtime permission prompts, and the "Mark as Completed" quick action.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _completedReminderController =
      StreamController<String>.broadcast();
  final StreamController<String> _tappedReminderController =
      StreamController<String>.broadcast();

  bool _initialized = false;

  /// Emits reminder IDs completed via the notification quick action.
  Stream<String> get onReminderCompleted => _completedReminderController.stream;

  /// Emits reminder IDs tapped to open in the app.
  Stream<String> get onReminderTapped => _tappedReminderController.stream;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final localName = tz.local.name;
      if (localName.isEmpty) {
        tz.setLocalLocation(tz.UTC);
      }
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _handleResponse,
        onDidReceiveBackgroundNotificationResponse:
            onBackgroundNotificationResponse,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  void _handleResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    if (response.actionId == _completeActionId) {
      _completedReminderController.add(payload);
    } else {
      _tappedReminderController.add(payload);
    }
  }

  /// Requests Android 13+ notification and exact alarm permissions cleanly.
  Future<void> requestPermissions() async {
    if (!_initialized) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    try {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  /// Schedules or cancels a local notification for [reminder] depending on
  /// whether it is incomplete and has a future due date.
  Future<void> syncReminder(ReminderItem reminder, {String? listName}) async {
    if (!_initialized) return;
    await cancelReminder(reminder.notificationId);

    final due = reminder.dueDate;
    if (reminder.isCompleted || due == null || reminder.title.trim().isEmpty) {
      return;
    }

    final scheduledLocal = reminder.hasTime
        ? DateTime(due.year, due.month, due.day, due.hour, due.minute)
        : DateTime(due.year, due.month, due.day, 9, 0);

    if (!scheduledLocal.isAfter(DateTime.now())) {
      return;
    }

    final tzScheduled = tz.TZDateTime.from(scheduledLocal, tz.local);

    final matchComponents = switch (reminder.repeatRule) {
      RepeatRule.daily => DateTimeComponents.time,
      RepeatRule.weekly => DateTimeComponents.dayOfWeekAndTime,
      RepeatRule.monthly => DateTimeComponents.dayOfMonthAndTime,
      RepeatRule.yearly => DateTimeComponents.dateAndTime,
      _ => null,
    };

    final androidDetails = AndroidNotificationDetails(
      reminder.isUrgent ? 'reminders_urgent_alarm' : _channelId,
      reminder.isUrgent ? 'Urgent Alarms' : _channelName,
      channelDescription: reminder.isUrgent
          ? 'Full-screen alarm alerts for urgent reminders'
          : 'Alerts for scheduled reminders',
      importance: reminder.isUrgent ? Importance.max : Importance.high,
      priority: reminder.isUrgent ? Priority.max : Priority.high,
      fullScreenIntent: reminder.isUrgent,
      actions: const [
        AndroidNotificationAction(
          _completeActionId,
          'Mark as Completed',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    final details = NotificationDetails(android: androidDetails);
    final body = reminder.notes.trim().isNotEmpty
        ? reminder.notes.trim()
        : (listName ?? 'Reminders');

    try {
      await _plugin.zonedSchedule(
        id: reminder.notificationId,
        title: reminder.title.trim(),
        body: body,
        scheduledDate: tzScheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: reminder.id,
        matchDateTimeComponents: matchComponents,
      );
    } catch (_) {
      // Fall back gracefully to inexact alarm if exact alarm permission is denied.
      try {
        await _plugin.zonedSchedule(
          id: reminder.notificationId,
          title: reminder.title.trim(),
          body: body,
          scheduledDate: tzScheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: reminder.id,
          matchDateTimeComponents: matchComponents,
        );
      } catch (e) {
        debugPrint('Notification scheduling failed: $e');
      }
    }
  }

  Future<void> cancelReminder(int notificationId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: notificationId);
    } catch (_) {}
  }

  Future<void> rescheduleAll(
    List<ReminderItem> reminders,
    Map<String, String> listNamesById,
  ) async {
    if (!_initialized) return;
    for (final reminder in reminders) {
      if (!reminder.isCompleted && reminder.dueDate != null) {
        await syncReminder(reminder, listName: listNamesById[reminder.listId]);
      }
    }
  }
}
