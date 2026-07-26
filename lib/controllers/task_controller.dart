import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import '../services/task_service.dart';

class TaskController extends ChangeNotifier {
  TaskController([TaskService? service]) : _service = service ?? TaskService();

  final TaskService _service;
  List<StudentTask> _tasks = [];
  bool _isLoading = false;

  List<StudentTask> get tasks => List.unmodifiable(_tasks);
  bool get isLoading => _isLoading;

  int get pendingCount => _tasks
      .where((t) => t.status == TaskStatus.pending && !t.isOverdue)
      .length;
  int get completedCount =>
      _tasks.where((t) => t.status == TaskStatus.completed).length;
  int get overdueCount => _tasks.where((t) => t.isOverdue).length;

  List<StudentTask> get pendingTasks => _tasks
      .where((t) => t.status == TaskStatus.pending && !t.isOverdue)
      .toList();
  List<StudentTask> get completedTasks =>
      _tasks.where((t) => t.status == TaskStatus.completed).toList();
  List<StudentTask> get overdueTasks =>
      _tasks.where((t) => t.isOverdue).toList();

  List<StudentTask> getTasksForCourse(String course) {
    return _tasks.where((task) => task.course == course).toList();
  }

  double getCourseProgress(String course) {
    final courseTasks = getTasksForCourse(course);
    if (courseTasks.isEmpty) return 0.0;

    final completed = courseTasks
        .where((t) => t.status == TaskStatus.completed)
        .length;
    return (completed / courseTasks.length) * 100;
  }

  int getCompletedCountForCourse(String course) {
    return getTasksForCourse(course)
        .where((t) => t.status == TaskStatus.completed)
        .length;
  }

  int getTotalCountForCourse(String course) {
    return getTasksForCourse(course).length;
  }

  List<StudentTask> searchTasks(String query) {
    if (query.isEmpty) return _tasks;
    final lowerQuery = query.toLowerCase();
    return _tasks.where((task) {
      return task.title.toLowerCase().contains(lowerQuery) ||
          task.course.toLowerCase().contains(lowerQuery) ||
          (task.description?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  List<StudentTask> getTasksForDate(DateTime date) {
    return _tasks.where((task) {
      return task.deadline.year == date.year &&
          task.deadline.month == date.month &&
          task.deadline.day == date.day;
    }).toList();
  }

  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();

    try {
      _tasks = await _service.load();
      await ReminderService.syncFromTasks(_tasks);
    } catch (e) {
      debugPrint('Error loading tasks: $e');
      _tasks = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTask(StudentTask task) async {
    final saved = await _service.add(task);
    _tasks = [..._tasks, saved];
    await _scheduleNotifications(saved);
    notifyListeners();
  }

  Future<void> updateTask(StudentTask updatedTask) async {
    final index = _tasks.indexWhere((t) => t.id == updatedTask.id);
    if (index == -1) return;

    try {
      await NotificationService.cancelTaskNotifications(_tasks[index].id);
    } catch (e) {
      debugPrint('Error canceling notifications: $e');
    }

    final saved = await _service.update(updatedTask);
    _tasks = [..._tasks]..[index] = saved;
    await _scheduleNotifications(saved);
    notifyListeners();
  }

  Future<void> deleteTask(String taskId) async {
    try {
      await NotificationService.cancelTaskNotifications(taskId);
    } catch (e) {
      debugPrint('Error canceling notifications: $e');
    }

    await _service.delete(taskId);
    _tasks = _tasks.where((t) => t.id != taskId).toList();
    await ReminderService.removeTaskReminder(taskId);
    notifyListeners();
  }

  Future<void> toggleTaskStatus(String taskId) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = _tasks[index];
    final newStatus = task.status == TaskStatus.completed
        ? TaskStatus.pending
        : TaskStatus.completed;
    final updated = task.copyWith(status: newStatus);
    final saved = await _service.update(updated);
    _tasks = [..._tasks]..[index] = saved;
    await ReminderService.upsertTaskReminder(saved);
    notifyListeners();
  }

  StudentTask? getTaskById(String id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearLocal() async {
    _tasks = [];
    notifyListeners();
  }

  Future<void> _scheduleNotifications(StudentTask task) async {
    await ReminderService.upsertTaskReminder(task);

    if (task.status != TaskStatus.pending) return;

    try {
      final notifId = task.id.hashCode & 0x7fffffff;
      final type =
          (task.taskType?.trim().isNotEmpty == true) ? task.taskType! : 'Task';
      final course =
          task.course.trim().isNotEmpty ? task.course.trim() : task.title;
      final due = task.deadline;
      final months = [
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
      final dateLabel = '${months[due.month - 1]} ${due.day}, ${due.year}';

      await NotificationService.scheduleHoursBeforeNotification(
        id: notifId,
        title: 'Upcoming $type: $course',
        body:
            'Deadline is approaching on $dateLabel. Make sure to complete your preparation!',
        deadline: task.deadline,
        hours: 12,
      );
    } catch (e) {
      debugPrint('Error scheduling notifications: $e');
    }
  }
}
