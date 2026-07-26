import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/grade_entry.dart';
import '../models/task.dart';

class StorageService {
  static const String _tasksKey = 'tasks_storage';
  static const String _themeKey = 'theme_mode';
  static const String _lastEmailKey = 'last_email';
  static const String _savedEmailKey = 'saved_email';
  static const String _savedPasswordKey = 'saved_password';
  static const String _savedNameKey = 'saved_name';
  static const String _rememberMeKey = 'remember_me';
  static const String _onboardingSeenKey = 'onboarding_seen';
  static const String _profilePhotoPrefix = 'profile_photo_';
  static const String _fieldOfStudyPrefix = 'field_of_study_';
  static const String _profileNamePrefix = 'profile_name_';
  static const String _gradesPrefix = 'grades_';

  // Ruan task-at offline
  static Future<void> saveTasks(List<StudentTask> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = tasks.map((task) => task.toJson()).toList();
    await prefs.setString(_tasksKey, jsonEncode(tasksJson));
  }

  // Lexon task-at nga storage
  static Future<List<StudentTask>> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJsonString = prefs.getString(_tasksKey);
    
    if (tasksJsonString == null) {
      return [];
    }

    try {
      final List<dynamic> tasksJson = jsonDecode(tasksJsonString);
      return tasksJson
          .map((json) => StudentTask.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Fshin të gjitha task-at
  static Future<void> clearTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tasksKey);
  }

  // Ruan theme mode
  static Future<void> saveThemeMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, isDark);
  }

  // Lexon theme mode
  static Future<bool> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeKey) ?? false;
  }

  // Ruan email-in e fundit
  static Future<void> saveLastEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastEmailKey, email);
  }

  // Lexon email-in e fundit
  static Future<String?> loadLastEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastEmailKey);
  }

  // Ruan të dhënat e login (nëse remember me është aktiv)
  static Future<void> saveLoginData({
    required String email,
    required String password,
    String? name,
    required bool rememberMe,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, rememberMe);
    
    if (rememberMe) {
      await prefs.setString(_savedEmailKey, email);
      await prefs.setString(_savedPasswordKey, password);
      if (name != null) {
        await prefs.setString(_savedNameKey, name);
      }
    } else {
      // Fshi të dhënat e ruajtura nëse remember me është i çaktivizuar
      await prefs.remove(_savedEmailKey);
      await prefs.remove(_savedPasswordKey);
      await prefs.remove(_savedNameKey);
    }
  }

  // Lexon të dhënat e ruajtura
  static Future<Map<String, String?>> loadSavedLoginData() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(_rememberMeKey) ?? false;
    
    if (!rememberMe) {
      return {'email': null, 'password': null, 'name': null};
    }
    
    return {
      'email': prefs.getString(_savedEmailKey),
      'password': prefs.getString(_savedPasswordKey),
      'name': prefs.getString(_savedNameKey),
    };
  }

  // Kontrollon nëse remember me është aktiv
  static Future<bool> isRememberMeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  // Ruan nëse onboarding është parë
  static Future<void> setOnboardingSeen(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingSeenKey, seen);
  }
  
  // Kontrollon nëse onboarding është parë
  static Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingSeenKey) ?? false;
  }

  static String _profilePhotoKey(String email) =>
      '$_profilePhotoPrefix${email.trim().toLowerCase()}';

  static Future<void> saveProfilePhoto({
    required String email,
    required String base64Image,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profilePhotoKey(email), base64Image);
  }

  static Future<String?> loadProfilePhoto(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_profilePhotoKey(email));
  }

  static Future<void> clearProfilePhoto(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profilePhotoKey(email));
  }

  static String _fieldOfStudyKey(String email) =>
      '$_fieldOfStudyPrefix${email.trim().toLowerCase()}';

  static Future<void> saveFieldOfStudy({
    required String email,
    required String fieldOfStudy,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fieldOfStudyKey(email), fieldOfStudy.trim());
  }

  static Future<String?> loadFieldOfStudy(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_fieldOfStudyKey(email));
  }

  static String _profileNameKey(String email) =>
      '$_profileNamePrefix${email.trim().toLowerCase()}';

  static Future<void> saveProfileName({
    required String email,
    required String name,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileNameKey(email), name.trim());
  }

  static Future<String?> loadProfileName(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_profileNameKey(email));
  }

  static const String _studySessionsPrefix = 'study_sessions_';

  static String _studySessionsKey(String email) =>
      '$_studySessionsPrefix${email.trim().toLowerCase()}';

  static Future<void> saveStudySession({
    required String email,
    required String course,
    required double hours,
    required DateTime date,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadStudySessions(email);
    existing.add({
      'course': course,
      'hours': hours,
      'date': date.toIso8601String(),
    });
    await prefs.setString(
      _studySessionsKey(email),
      jsonEncode(existing),
    );
  }

  static Future<List<Map<String, dynamic>>> loadStudySessions(
    String email,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_studySessionsKey(email));
    if (raw == null) return [];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<double> getWeeklyStudiedHours(String email) async {
    final sessions = await loadStudySessions(email);
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartDate =
        DateTime(weekStart.year, weekStart.month, weekStart.day);
    final weekEnd = weekStartDate.add(const Duration(days: 7));

    var total = 0.0;
    for (final session in sessions) {
      final dateStr = session['date'] as String?;
      if (dateStr == null) continue;
      final date = DateTime.tryParse(dateStr);
      if (date == null) continue;
      final sessionDate = DateTime(date.year, date.month, date.day);
      if (!sessionDate.isBefore(weekStartDate) &&
          sessionDate.isBefore(weekEnd)) {
        total += (session['hours'] as num?)?.toDouble() ?? 0;
      }
    }
    return total;
  }

  static const String _legacyStudyHoursKey = 'study_hours';

  static String plannedStudyHoursKey(String email) =>
      'study_hours_${email.trim().toLowerCase()}';

  static Future<List<String>> loadPlannedStudyHours(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final userHours = prefs.getStringList(plannedStudyHoursKey(email));
    if (userHours != null && userHours.isNotEmpty) {
      return userHours;
    }
    return prefs.getStringList(_legacyStudyHoursKey) ?? [];
  }

  static Future<void> savePlannedStudyHours({
    required String email,
    required List<String> hours,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(plannedStudyHoursKey(email), hours);
    await prefs.setStringList(_legacyStudyHoursKey, hours);
  }

  /// Weekly goal = sum of daily planned hours from Question 2/2.
  static Future<double> loadWeeklyGoalFromQuestion2(String email) async {
    final hours = await loadPlannedStudyHours(email);
    var total = 0.0;
    for (final value in hours) {
      total += double.tryParse(value) ?? 0;
    }
    return total;
  }

  /// Total studied hours from all Add Study Session entries.
  static Future<double> getTotalStudiedHours(String email) async {
    final sessions = await loadStudySessions(email);
    var total = 0.0;
    for (final session in sessions) {
      total += (session['hours'] as num?)?.toDouble() ?? 0;
    }
    return total;
  }

  static const String _remindersKey = 'task_reminders';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _reminder1DayKey = 'reminder_1_day_before';
  static const String _reminder1HourKey = 'reminder_1_hour_before';

  static Future<bool> areNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  static Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsEnabledKey, enabled);
  }

  static Future<bool> isReminder1DayBeforeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_reminder1DayKey) ?? true;
  }

  static Future<void> setReminder1DayBeforeEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminder1DayKey, enabled);
  }

  static Future<bool> isReminder1HourBeforeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_reminder1HourKey) ?? true;
  }

  static Future<void> setReminder1HourBeforeEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminder1HourKey, enabled);
  }

  static Future<List<Map<String, dynamic>>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remindersKey);
    if (raw == null) return [];

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveReminders(
    List<Map<String, dynamic>> reminders,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadReminders();
    final firedById = {
      for (final item in existing)
        item['id'] as String: List<String>.from(
          item['firedOffsets'] as List<dynamic>? ?? [],
        ),
    };

    final merged = reminders
        .map(
          (reminder) => {
            ...reminder,
            'firedOffsets': firedById[reminder['id']] ?? <String>[],
          },
        )
        .toList();

    await prefs.setString(_remindersKey, jsonEncode(merged));
  }

  static Future<void> upsertReminder({
    required String id,
    required String title,
    required DateTime dueDate,
    String? taskType,
    String? course,
    DateTime? registeredAt,
  }) async {
    final reminders = await loadReminders();
    final index = reminders.indexWhere((item) => item['id'] == id);
    final dueIso = dueDate.toIso8601String();
    final isNewOrDeadlineChanged = index == -1 ||
        reminders[index]['dueDate'] != dueIso;

    final existingFired = index == -1
        ? <String>[]
        : List<String>.from(
            reminders[index]['firedOffsets'] as List<dynamic>? ?? [],
          );

    // Keep day/hour fired flags only when deadline is unchanged.
    final firedOffsets = isNewOrDeadlineChanged
        ? <String>[]
        : existingFired;

    final entry = {
      'id': id,
      'title': title,
      'course': course ??
          (index == -1 ? '' : (reminders[index]['course'] as String? ?? '')),
      'dueDate': dueIso,
      'taskType': taskType ?? '',
      'registeredAt': isNewOrDeadlineChanged
          ? (registeredAt ?? DateTime.now()).toIso8601String()
          : (reminders[index]['registeredAt'] as String? ??
              DateTime.now().toIso8601String()),
      'firedOffsets': firedOffsets,
    };

    if (index == -1) {
      reminders.add(entry);
    } else {
      reminders[index] = entry;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_remindersKey, jsonEncode(reminders));
  }

  static Future<void> removeReminder(String id) async {
    final reminders = await loadReminders();
    reminders.removeWhere((item) => item['id'] == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_remindersKey, jsonEncode(reminders));
  }

  static Future<void> updateReminderFiredOffsets(
    String id,
    List<String> firedOffsets,
  ) async {
    final reminders = await loadReminders();
    final index = reminders.indexWhere((item) => item['id'] == id);
    if (index == -1) return;

    reminders[index] = {
      ...reminders[index],
      'firedOffsets': firedOffsets,
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_remindersKey, jsonEncode(reminders));
  }

  static String _gradesKey(String email) =>
      '$_gradesPrefix${email.trim().toLowerCase()}';

  static Future<List<GradeEntry>> loadGrades(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_gradesKey(email));
    if (raw == null || raw.isEmpty) return [];

    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => GradeEntry.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveGrades(String email, List<GradeEntry> grades) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(grades.map((g) => g.toJson()).toList());
    await prefs.setString(_gradesKey(email), encoded);
  }
}