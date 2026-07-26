import 'dart:async';

import '../models/task.dart';
import 'platform_notifications/platform_notifications.dart';
import 'storage_service.dart';

class ReminderService {
  static Timer? _timer;
  static final Map<String, List<Timer>> _delayTimers = {};

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static Future<void> initialize() async {
    if (PlatformNotifications.isSupported) {
      await PlatformNotifications.syncPermissionFromSystem();
      if (!PlatformNotifications.isGranted) {
        await PlatformNotifications.requestPermission();
      }
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      checkReminders();
    });
    await checkReminders();
  }

  static Future<void> syncFromTasks(List<StudentTask> tasks) async {
    final pendingTasks = tasks
        .where((task) => task.status == TaskStatus.pending)
        .toList();

    final existing = await StorageService.loadReminders();
    final byId = {
      for (final item in existing) item['id'] as String: item,
    };

    await StorageService.saveReminders(
      pendingTasks
          .map(
            (task) {
              final prev = byId[task.id];
              return {
                'id': task.id,
                'title': task.title,
                'course': task.course,
                'dueDate': task.deadline.toIso8601String(),
                'taskType': task.taskType ?? '',
                if (prev?['registeredAt'] != null)
                  'registeredAt': prev!['registeredAt'],
              };
            },
          )
          .toList(),
    );

    await checkReminders();
  }

  static Future<void> upsertTaskReminder(StudentTask task) async {
    if (task.status != TaskStatus.pending) {
      _cancelDelayTimers(task.id);
      await StorageService.removeReminder(task.id);
      return;
    }

    await StorageService.upsertReminder(
      id: task.id,
      title: task.title,
      course: task.course,
      dueDate: task.deadline,
      taskType: task.taskType,
      registeredAt: DateTime.now(),
    );

    await _scheduleRegistrationTimers(task.id);
    await checkReminders();
  }

  static Future<void> removeTaskReminder(String taskId) async {
    _cancelDelayTimers(taskId);
    await StorageService.removeReminder(taskId);
  }

  static void _cancelDelayTimers(String taskId) {
    final timers = _delayTimers.remove(taskId);
    if (timers == null) return;
    for (final timer in timers) {
      timer.cancel();
    }
  }

  static String _assignmentType(Map<String, dynamic> reminder) {
    final type = (reminder['taskType'] as String?)?.trim() ?? '';
    if (type.isNotEmpty) return type;
    return 'Task';
  }

  static String _subjectName(Map<String, dynamic> reminder) {
    final course = (reminder['course'] as String?)?.trim() ?? '';
    if (course.isNotEmpty) return course;
    final title = (reminder['title'] as String?)?.trim() ?? '';
    if (title.isNotEmpty) return title;
    return 'your course';
  }

  static String _formatDeadlineDate(DateTime dueDate) {
    return '${_months[dueDate.month - 1]} ${dueDate.day}, ${dueDate.year}';
  }

  /// Title: "Upcoming Quiz: Algoritme"
  static String notificationTitle(Map<String, dynamic> reminder) {
    return 'Upcoming ${_assignmentType(reminder)}: ${_subjectName(reminder)}';
  }

  /// Body shared by both reminder times.
  static String notificationBody(DateTime dueDate) {
    return 'Deadline is approaching on ${_formatDeadlineDate(dueDate)}. '
        'Make sure to complete your preparation!';
  }

  /// Schedules notification 5 minutes after the task is registered.
  static Future<void> _scheduleRegistrationTimers(String taskId) async {
    _cancelDelayTimers(taskId);

    if (!await StorageService.areNotificationsEnabled()) return;
    if (!PlatformNotifications.isGranted) {
      await PlatformNotifications.syncPermissionFromSystem();
      if (!PlatformNotifications.isGranted) return;
    }

    final reminders = await StorageService.loadReminders();
    Map<String, dynamic>? reminder;
    for (final item in reminders) {
      if (item['id'] == taskId) {
        reminder = item;
        break;
      }
    }
    if (reminder == null) return;

    final registeredAtRaw = reminder['registeredAt'] as String?;
    if (registeredAtRaw == null) return;

    final registeredAt = DateTime.parse(registeredAtRaw);
    final firedOffsets = List<String>.from(
      reminder['firedOffsets'] as List<dynamic>? ?? [],
    );

    if (firedOffsets.contains('after_5_min')) return;

    final delay = registeredAt
        .add(const Duration(minutes: 5))
        .difference(DateTime.now());

    if (delay.isNegative || delay == Duration.zero) {
      await _fireOffset(taskId, 'after_5_min');
      return;
    }

    _delayTimers[taskId] = [
      Timer(delay, () {
        _fireOffset(taskId, 'after_5_min');
      }),
    ];
  }

  static Future<void> _fireOffset(String id, String offset) async {
    if (!await StorageService.areNotificationsEnabled()) return;
    if (!PlatformNotifications.isGranted) return;

    final reminders = await StorageService.loadReminders();
    final index = reminders.indexWhere((item) => item['id'] == id);
    if (index == -1) return;

    final reminder = reminders[index];
    final firedOffsets = List<String>.from(
      reminder['firedOffsets'] as List<dynamic>? ?? [],
    );
    if (firedOffsets.contains(offset)) return;

    final dueDate = _effectiveDeadline(
      DateTime.parse(reminder['dueDate'] as String),
    );

    PlatformNotifications.show(
      title: notificationTitle(reminder),
      body: notificationBody(dueDate),
    );
    firedOffsets.add(offset);
    await StorageService.updateReminderFiredOffsets(id, firedOffsets);
  }

  static Future<void> checkReminders() async {
    if (!await StorageService.areNotificationsEnabled()) return;
    if (!PlatformNotifications.isGranted) {
      await PlatformNotifications.syncPermissionFromSystem();
      if (!PlatformNotifications.isGranted) return;
    }

    final now = DateTime.now();
    final reminders = await StorageService.loadReminders();

    for (final reminder in reminders) {
      final id = reminder['id'] as String;
      final dueDate = _effectiveDeadline(
        DateTime.parse(reminder['dueDate'] as String),
      );
      final firedOffsets = List<String>.from(
        reminder['firedOffsets'] as List<dynamic>? ?? [],
      );

      final registeredAtRaw = reminder['registeredAt'] as String?;
      if (registeredAtRaw != null && !firedOffsets.contains('after_5_min')) {
        final registeredAt = DateTime.parse(registeredAtRaw);
        if (!now.isBefore(registeredAt.add(const Duration(minutes: 5)))) {
          PlatformNotifications.show(
            title: notificationTitle(reminder),
            body: notificationBody(dueDate),
          );
          firedOffsets.add('after_5_min');
          await StorageService.updateReminderFiredOffsets(id, firedOffsets);
        } else {
          await _scheduleRegistrationTimers(id);
        }
      }

      // 12 hours before deadline
      if (!firedOffsets.contains('12_hours_before') &&
          _shouldFireHoursBefore(now, dueDate, hours: 12)) {
        PlatformNotifications.show(
          title: notificationTitle(reminder),
          body: notificationBody(dueDate),
        );
        firedOffsets.add('12_hours_before');
        await StorageService.updateReminderFiredOffsets(id, firedOffsets);
      }
    }
  }

  static DateTime _effectiveDeadline(DateTime deadline) {
    if (deadline.hour == 0 &&
        deadline.minute == 0 &&
        deadline.second == 0 &&
        deadline.millisecond == 0) {
      return DateTime(deadline.year, deadline.month, deadline.day, 23, 59);
    }
    return deadline;
  }

  static bool _shouldFireHoursBefore(
    DateTime now,
    DateTime dueDate, {
    required int hours,
  }) {
    if (!now.isBefore(dueDate)) return false;
    final trigger = dueDate.subtract(Duration(hours: hours));
    return !now.isBefore(trigger);
  }

  static void dispose() {
    _timer?.cancel();
    _timer = null;
    for (final timers in _delayTimers.values) {
      for (final timer in timers) {
        timer.cancel();
      }
    }
    _delayTimers.clear();
  }
}
