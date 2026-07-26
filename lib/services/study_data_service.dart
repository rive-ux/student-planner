import 'package:supabase_flutter/supabase_flutter.dart';

/// Planned weekly hours + study sessions stored in Supabase per user.
class StudyDataService {
  StudyDataService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  /// Monday=0 … Sunday=6 (same order as the UI).
  Future<List<String>> loadPlannedHours() async {
    final userId = _userId;
    if (userId == null) return List.filled(7, '0');

    final response = await _client
        .from('study_hours_planned')
        .select('day_of_week, hours')
        .eq('user_id', userId);

    final hours = List.filled(7, '0');
    for (final row in response as List) {
      final day = (row['day_of_week'] as num).toInt();
      if (day < 0 || day > 6) continue;
      final value = (row['hours'] as num?)?.toDouble() ?? 0;
      hours[day] = value.round().toString();
    }
    return hours;
  }

  Future<void> savePlannedHours(List<String> hours) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final rows = <Map<String, dynamic>>[];
    for (var i = 0; i < 7; i++) {
      final value = i < hours.length ? (double.tryParse(hours[i]) ?? 0) : 0;
      rows.add({
        'user_id': userId,
        'day_of_week': i,
        'hours': value,
      });
    }

    await _client.from('study_hours_planned').upsert(
          rows,
          onConflict: 'user_id,day_of_week',
        );
  }

  Future<double> weeklyGoal() async {
    final hours = await loadPlannedHours();
    var total = 0.0;
    for (final value in hours) {
      total += double.tryParse(value) ?? 0;
    }
    return total;
  }

  Future<void> addSession({
    required String course,
    required double hours,
    required DateTime date,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final dateOnly =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    await _client.from('study_sessions').insert({
      'user_id': userId,
      'course_name': course.trim(),
      'hours': hours,
      'session_date': dateOnly,
    });
  }

  Future<List<Map<String, dynamic>>> loadSessions() async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _client
        .from('study_sessions')
        .select()
        .eq('user_id', userId)
        .order('session_date', ascending: false);

    return (response as List).map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      return {
        'course': map['course_name'],
        'hours': map['hours'],
        'date': map['session_date']?.toString(),
      };
    }).toList();
  }

  Future<double> totalStudiedHours() async {
    final sessions = await loadSessions();
    var total = 0.0;
    for (final session in sessions) {
      total += (session['hours'] as num?)?.toDouble() ?? 0;
    }
    return total;
  }
}
