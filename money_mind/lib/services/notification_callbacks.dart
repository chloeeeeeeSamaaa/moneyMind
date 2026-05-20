import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TOP-LEVEL CALLBACKS
// Must be in their own file (NOT inside a class file) so the background
// isolate spawned by android_alarm_manager_plus can resolve them via
// @pragma('vm:entry-point'). Placing them inside notification_service.dart
// alongside a class causes silent resolution failures in background isolates.
// ─────────────────────────────────────────────────────────────────────────────

@pragma('vm:entry-point')
Future<void> fireJournalNotification() async {
  // Required for background isolate to use platform channels
  WidgetsFlutterBinding.ensureInitialized();

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  // ✅ Re-create channel in background isolate — channels don't carry over
 final android =
    plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      'journal_channel',
      'Journal Reminders',
      description: 'Daily journal reminder notifications',
      importance: Importance.max,
    ),
  );

  await plugin.show(
    AppConstants.journalNotificationId,
    '📝 Journal Time!',
    'How was your day? Write a quick reflection.',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'journal_channel',
        'Journal Reminders',
        channelDescription: 'Daily journal reminder notifications',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        icon: '@mipmap/ic_launcher',
        autoCancel: true,
      ),
    ),
  );

  // Reschedule for tomorrow
  final prefs = await SharedPreferences.getInstance();
  final bool enabled =
      prefs.getBool(AppConstants.reminderEnabledKey) ?? false;
  if (!enabled) return;

  final int hour = prefs.getInt(AppConstants.journalReminderHourKey) ?? 20;
  final int minute =
      prefs.getInt(AppConstants.journalReminderMinuteKey) ?? 0;

  final now = DateTime.now();
  final next = DateTime(now.year, now.month, now.day + 1, hour, minute);

  await AndroidAlarmManager.oneShotAt(
    next,
    AppConstants.journalNotificationId,
    fireJournalNotification,
    exact: true,
    wakeup: true,
    rescheduleOnReboot: true,
    alarmClock: true,
  );
  debugPrint('✅ Journal alarm rescheduled for tomorrow: $next');
}

@pragma('vm:entry-point')
Future<void> fireGoalNotification() async {
  WidgetsFlutterBinding.ensureInitialized();

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  final android =
    plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      'goal_channel',
      'Goal Reminders',
      description: 'Goal deadline notifications',
      importance: Importance.max,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final List<String> goalAlarmIds =
      prefs.getStringList('goal_alarm_ids') ?? [];

  String title = 'Your Goal';
  for (final idStr in goalAlarmIds) {
    final storedTime = prefs.getInt('goal_notif_${idStr}_time');
    if (storedTime != null) {
      final alarmTime = DateTime.fromMillisecondsSinceEpoch(storedTime);
      if (DateTime.now()
          .isAfter(alarmTime.subtract(const Duration(minutes: 5)))) {
        title =
            prefs.getString('goal_notif_${idStr}_title') ?? 'Your Goal';
        await prefs.remove('goal_notif_${idStr}_title');
        await prefs.remove('goal_notif_${idStr}_time');
        final updatedIds =
            goalAlarmIds.where((id) => id != idStr).toList();
        await prefs.setStringList('goal_alarm_ids', updatedIds);
        break;
      }
    }
  }

  await plugin.show(
    DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
    '🎯 Goal Deadline in 3 Days!',
    '$title is due soon. Keep saving to reach your target!',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'goal_channel',
        'Goal Reminders',
        channelDescription: 'Goal deadline notifications',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        autoCancel: true,
      ),
    ),
  );
  debugPrint('✅ Goal notification fired for: $title');
}

@pragma('vm:entry-point')
Future<void> fireBillNotification() async {
  WidgetsFlutterBinding.ensureInitialized();

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  final android =
      plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      'bill_channel',
      'Bill Reminders',
      description: 'Bill payment reminder notifications',
      importance: Importance.max,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  final List<String> billAlarmIds =
      prefs.getStringList('bill_alarm_ids') ?? [];

  String billName = 'A bill';
  String matchedId = '';

  for (final idStr in billAlarmIds) {
    final storedTime = prefs.getInt('bill_notif_${idStr}_time');
    if (storedTime != null) {
      final alarmTime = DateTime.fromMillisecondsSinceEpoch(storedTime);
      if (DateTime.now()
          .isAfter(alarmTime.subtract(const Duration(minutes: 5)))) {
        billName = prefs.getString('bill_notif_${idStr}_name') ?? 'A bill';
        matchedId = idStr;
        await prefs.remove('bill_notif_${idStr}_name');
        await prefs.remove('bill_notif_${idStr}_time');
        break;
      }
    }
  }

  if (matchedId.isNotEmpty) {
    final updatedIds = billAlarmIds.where((id) => id != matchedId).toList();
    await prefs.setStringList('bill_alarm_ids', updatedIds);
  }

  await plugin.show(
    DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
    '💳 Bill Due Soon!',
    '$billName is due soon. Don\'t forget to pay!',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'bill_channel',
        'Bill Reminders',
        channelDescription: 'Bill payment reminder notifications',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        icon: '@mipmap/ic_launcher',
        autoCancel: true,
      ),
    ),
  );
  debugPrint('✅ Bill notification fired for: $billName');

  // suppress unused constant — referenced for channel organisation
  // ignore: unused_local_variable
  const _ = AppConstants.billNotificationId;
}