import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/app_constants.dart';
import 'notification_callbacks.dart';

class NotificationService {
  static final NotificationService _instance =
      NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Notification tapped: ${response.id}');
      },
    );

    if (Platform.isAndroid) {
     final android =
    _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    }

    await _createChannels();

    // ✅ AndroidAlarmManager.initialize() is now called in main() before this.
    // Do NOT call it here again — calling it twice causes issues on some devices.

    _initialized = true;
    debugPrint('✅ NotificationService initialized');
  }

  Future<void> _createChannels() async {
  final android =
    _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    await android.createNotificationChannel(const AndroidNotificationChannel(
      'journal_channel',
      'Journal Reminders',
      description: 'Daily journal reminder notifications',
      importance: Importance.max,
      showBadge: true,
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      'goal_channel',
      'Goal Reminders',
      description: 'Goal deadline notifications',
      importance: Importance.max,
      showBadge: true,
    ));

    await android.createNotificationChannel(const AndroidNotificationChannel(
      'bill_channel',
      'Bill Reminders',
      description: 'Bill payment reminder notifications',
      importance: Importance.max,
      showBadge: true,
    ));

    debugPrint('✅ Notification channels created');
  }

Future<String> requestPermission() async {
  final prefs = await SharedPreferences.getInstance();

  // ANDROID
  if (Platform.isAndroid) {
    final android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      final bool notifsEnabled =
          await android.areNotificationsEnabled() ?? false;

      if (!notifsEnabled) {
        if (prefs.getBool('notif_asked') == true) {
          return 'denied';
        }

        final bool granted =
            await android.requestNotificationsPermission() ?? false;

        await prefs.setBool('notif_asked', true);
        await prefs.setBool('notif_granted', granted);

        if (!granted) return 'denied';
      } else {
        await prefs.setBool('notif_granted', true);
      }

      final exactStatus =
          await Permission.scheduleExactAlarm.status;

      if (!exactStatus.isGranted) {
        final result =
            await Permission.scheduleExactAlarm.request();

        if (!result.isGranted) {
          return 'exact_alarm';
        }
      }

      final batteryStatus =
          await Permission.ignoreBatteryOptimizations.status;

      if (!batteryStatus.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }

      return 'granted';
    }
  }

  // IOS
  if (Platform.isIOS) {
    final ios =
        _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();

    if (ios != null) {
      if (prefs.getBool('notif_asked') == true) {
        return (prefs.getBool('notif_granted') ?? false)
            ? 'granted'
            : 'denied';
      }

      final bool granted =
          await ios.requestPermissions(
                alert: true,
                badge: true,
                sound: true,
              ) ??
              false;

      await prefs.setBool('notif_asked', true);
      await prefs.setBool('notif_granted', granted);

      return granted ? 'granted' : 'denied';
    }
  }

  return 'denied';
}

  Future<void> scheduleDailyJournalReminder({
    required int hour,
    required int minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.reminderEnabledKey, true);
    await prefs.setInt(AppConstants.journalReminderHourKey, hour);
    await prefs.setInt(AppConstants.journalReminderMinuteKey, minute);
    debugPrint('✅ Prefs saved: enabled=true, $hour:$minute');

    if (Platform.isAndroid) {
      await AndroidAlarmManager.cancel(AppConstants.journalNotificationId);

      final now = DateTime.now();
      var when = DateTime(now.year, now.month, now.day, hour, minute);

      if (when.isBefore(now) || when.difference(now).inSeconds <= 30) {
        when = when.add(const Duration(days: 1));
      }

      debugPrint(
          '✅ Scheduling journal alarm: $when (now: $now, diff: ${when.difference(now)})');

      await AndroidAlarmManager.oneShotAt(
        when,
        AppConstants.journalNotificationId,
        fireJournalNotification, // ✅ from notification_callbacks.dart
        exact: true,
        wakeup: true,
        rescheduleOnReboot: true,
        alarmClock: true,
      );
    } else {
      await _scheduleIOSReminder(hour: hour, minute: minute);
    }
  }

  Future<void> _scheduleIOSReminder({
    required int hour,
    required int minute,
  }) async {
    await _plugin.cancel(AppConstants.journalNotificationId);
    final now = tz.TZDateTime.now(tz.local);
    var when =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now) || when.difference(now).inSeconds <= 30) {
      when = when.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      AppConstants.journalNotificationId,
      '📝 Journal Time!',
      'How was your day? Write a quick reflection.',
      when,
      const NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelNotification(int id) async {
    if (Platform.isAndroid) {
      await AndroidAlarmManager.cancel(id);
    } else {
      await _plugin.cancel(id);
    }
    if (id == AppConstants.journalNotificationId) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.reminderEnabledKey, false);
      debugPrint('✅ Journal reminder cancelled');
    }
  }

  Future<void> cancelAllNotifications() async {
    if (Platform.isAndroid) {
      await AndroidAlarmManager.cancel(AppConstants.journalNotificationId);
      await AndroidAlarmManager.cancel(AppConstants.goalNotificationId);
    }
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.reminderEnabledKey, false);
  }

  Future<void> scheduleGoalReminder({
    required String goalId,
    required String goalTitle,
    required DateTime deadline,
    required double savedAmount,
    required double targetAmount,
  }) async {
    try {
      if (savedAmount >= targetAmount) return;

      final now = DateTime.now();

      // Deadline already passed — nothing to notify
      if (!deadline.isAfter(now)) return;

      // 3 days before is the ideal time; fall back to 1 hour from now
      // when the deadline is too close
      final ideal = deadline.subtract(const Duration(days: 3));
      final notifyDate = ideal.isAfter(now)
          ? ideal
          : now.add(const Duration(hours: 1));

      // If even the fallback overshoots the deadline, skip
      if (!notifyDate.isBefore(deadline)) {
        debugPrint('⚠️ Goal reminder skipped: deadline too close ($deadline)');
        return;
      }

      final alarmId = goalId.hashCode.abs() % 1048576;
      final alarmIdStr = alarmId.toString();

      if (Platform.isAndroid) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'goal_notif_${alarmIdStr}_title', goalTitle);
        await prefs.setInt('goal_notif_${alarmIdStr}_time',
            notifyDate.millisecondsSinceEpoch);

        final List<String> goalAlarmIds =
            prefs.getStringList('goal_alarm_ids') ?? [];
        if (!goalAlarmIds.contains(alarmIdStr)) {
          goalAlarmIds.add(alarmIdStr);
          await prefs.setStringList('goal_alarm_ids', goalAlarmIds);
        }

        await AndroidAlarmManager.cancel(alarmId);
        await AndroidAlarmManager.oneShotAt(
          notifyDate,
          alarmId,
          fireGoalNotification, // ✅ from notification_callbacks.dart
          exact: true,
          wakeup: true,
          rescheduleOnReboot: true,
          alarmClock: true,
        );
      } else {
        await _plugin.cancel(alarmId);
        await _plugin.zonedSchedule(
          alarmId,
          '🎯 Goal Deadline in 3 Days!',
          '$goalTitle is due soon. Keep saving!',
          tz.TZDateTime.from(notifyDate, tz.local),
          const NotificationDetails(
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
      debugPrint(
          '✅ Goal reminder set: "$goalTitle" on $notifyDate (alarmId: $alarmId)');
    } catch (e) {
      debugPrint('Goal Reminder Error: $e');
    }
  }

  Future<void> scheduleBillReminder({
    required String billId,
    required String billName,
    required DateTime dueDate,
    required int reminderDays,
  }) async {
    try {
      final now = DateTime.now();
      final notifyDate = dueDate.subtract(Duration(days: reminderDays));
      if (!notifyDate.isAfter(now)) return;

      final alarmId = billId.hashCode.abs() % 1048576;
      final alarmIdStr = alarmId.toString();

      if (Platform.isAndroid) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('bill_notif_${alarmIdStr}_name', billName);
        await prefs.setInt('bill_notif_${alarmIdStr}_time',
            notifyDate.millisecondsSinceEpoch);

        final List<String> billAlarmIds =
            prefs.getStringList('bill_alarm_ids') ?? [];
        if (!billAlarmIds.contains(alarmIdStr)) {
          billAlarmIds.add(alarmIdStr);
          await prefs.setStringList('bill_alarm_ids', billAlarmIds);
        }

        await AndroidAlarmManager.cancel(alarmId);
        await AndroidAlarmManager.oneShotAt(
          notifyDate,
          alarmId,
          fireBillNotification,
          exact: true,
          wakeup: true,
          rescheduleOnReboot: true,
          alarmClock: true,
        );
      } else {
        await _plugin.cancel(alarmId);
        await _plugin.zonedSchedule(
          alarmId,
          '💳 Bill Due Soon!',
          '$billName is due soon. Don\'t forget to pay!',
          tz.TZDateTime.from(notifyDate, tz.local),
          const NotificationDetails(
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
      debugPrint(
          '✅ Bill reminder set: "$billName" on $notifyDate (alarmId: $alarmId)');
    } catch (e) {
      debugPrint('Bill Reminder Error: $e');
    }
  }

  Future<void> cancelBillReminder(String billId) async {
    try {
      final alarmId = billId.hashCode.abs() % 1048576;
      final alarmIdStr = alarmId.toString();

      if (Platform.isAndroid) {
        await AndroidAlarmManager.cancel(alarmId);
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('bill_notif_${alarmIdStr}_name');
        await prefs.remove('bill_notif_${alarmIdStr}_time');
        final List<String> billAlarmIds =
            prefs.getStringList('bill_alarm_ids') ?? [];
        billAlarmIds.remove(alarmIdStr);
        await prefs.setStringList('bill_alarm_ids', billAlarmIds);
      } else {
        await _plugin.cancel(alarmId);
      }
      debugPrint('✅ Bill reminder cancelled (alarmId: $alarmId)');
    } catch (e) {
      debugPrint('Cancel bill reminder error: $e');
    }
  }

  Future<void> cancelGoalReminder(String goalId) async {
    try {
      final alarmId = goalId.hashCode.abs() % 1048576;
      final alarmIdStr = alarmId.toString();

      if (Platform.isAndroid) {
        await AndroidAlarmManager.cancel(alarmId);
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('goal_notif_${alarmIdStr}_title');
        await prefs.remove('goal_notif_${alarmIdStr}_time');
        final List<String> goalAlarmIds =
            prefs.getStringList('goal_alarm_ids') ?? [];
        goalAlarmIds.remove(alarmIdStr);
        await prefs.setStringList('goal_alarm_ids', goalAlarmIds);
      } else {
        await _plugin.cancel(alarmId);
      }
      debugPrint('✅ Goal reminder cancelled (alarmId: $alarmId)');
    } catch (e) {
      debugPrint('Cancel goal reminder error: $e');
    }
  }

  Future<Map<String, dynamic>> loadReminderPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'enabled': prefs.getBool(AppConstants.reminderEnabledKey) ?? false,
      'hour': prefs.getInt(AppConstants.journalReminderHourKey) ?? 20,
      'minute': prefs.getInt(AppConstants.journalReminderMinuteKey) ?? 0,
    };
  }

  Future<bool> isReminderScheduled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.reminderEnabledKey) ?? false;
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }
}