import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static int _showCounter = 900000;

  static bool get isInitialized => _initialized;

  static NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Task Reminders',
          channelDescription: 'Notifications for tasks and exams',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        windows: WindowsNotificationDetails(),
      );

  static Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'Student Planner',
      appUserModelId: 'Com.Example.AiMobileStudentTask',
      guid: 'd49b0314-ee7a-4626-bf79-97cdb8a991bb',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: iosSettings,
      windows: windowsSettings,
    );

    await _notifications.initialize(initSettings);
    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    if (!_initialized) await initialize();

    if (kIsWeb) return false;

    if (Platform.isAndroid) {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    }

    if (Platform.isIOS || Platform.isMacOS) {
      final ios = _notifications.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    // Windows toasts do not require a runtime permission prompt.
    if (Platform.isWindows) return true;

    return true;
  }

  static Future<bool> areNotificationsAllowed() async {
    if (!_initialized) await initialize();
    if (kIsWeb) return false;

    if (Platform.isAndroid) {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? false;
    }

    if (Platform.isWindows || Platform.isLinux) return _initialized;

    return true;
  }

  /// Shows a notification immediately (used by the 1-minute reminder checker).
  static Future<void> showNow({
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();

    _showCounter = (_showCounter + 1) & 0x7fffffff;
    await _notifications.show(
      _showCounter,
      title,
      body,
      _details,
    );
  }

  /// Schedules notification [hours] before deadline.
  /// If that moment already passed but the deadline is still ahead, shows now.
  static Future<void> scheduleHoursBeforeNotification({
    required int id,
    required String title,
    required String body,
    required DateTime deadline,
    int hours = 12,
  }) async {
    if (!_initialized) await initialize();

    final due = _effectiveDeadline(deadline);
    final notificationDate = due.subtract(Duration(hours: hours));
    final now = DateTime.now();

    if (due.isBefore(now)) return;

    if (notificationDate.isBefore(now)) {
      await showNow(title: title, body: body);
      return;
    }

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(notificationDate, tz.local),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// Schedules notification 1 day before deadline.
  static Future<void> scheduleDayBeforeNotification({
    required int id,
    required String title,
    required String body,
    required DateTime deadline,
  }) async {
    await scheduleHoursBeforeNotification(
      id: id,
      title: title,
      body: body,
      deadline: deadline,
      hours: 24,
    );
  }

  /// Schedules notification 1 hour before deadline.
  static Future<void> scheduleHourBeforeNotification({
    required int id,
    required String title,
    required String body,
    required DateTime deadline,
  }) async {
    await scheduleHoursBeforeNotification(
      id: id + 10000,
      title: title,
      body: body,
      deadline: deadline,
      hours: 1,
    );
  }

  static Future<void> cancelTaskNotifications(String taskId) async {
    final id = taskId.hashCode & 0x7fffffff;
    await _notifications.cancel(id);
    await _notifications.cancel(id + 10000);
  }

  /// Date-only deadlines (midnight) are treated as end of that day.
  static DateTime _effectiveDeadline(DateTime deadline) {
    if (deadline.hour == 0 &&
        deadline.minute == 0 &&
        deadline.second == 0 &&
        deadline.millisecond == 0) {
      return DateTime(deadline.year, deadline.month, deadline.day, 23, 59);
    }
    return deadline;
  }
}
