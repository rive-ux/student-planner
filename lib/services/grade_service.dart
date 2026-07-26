import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/grade_entry.dart';

class GradeService {
  GradeService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<List<GradeEntry>> load() async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _client
        .from('grades')
        .select()
        .eq('user_id', userId)
        .order('created_at');

    return (response as List)
        .map((row) => GradeEntry.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<GradeEntry> create({
    required String courseName,
    required String assignmentType,
    required int grade,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _client
        .from('grades')
        .insert({
          'user_id': userId,
          'course_name': courseName.trim(),
          'assignment_type': assignmentType,
          'grade': grade,
        })
        .select()
        .single();

    return GradeEntry.fromJson(Map<String, dynamic>.from(response));
  }

  Future<GradeEntry> update(GradeEntry entry) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _client
        .from('grades')
        .update({
          'course_name': entry.courseName.trim(),
          'assignment_type': entry.assignmentType,
          'grade': entry.grade,
        })
        .eq('id', entry.id)
        .eq('user_id', userId)
        .select()
        .single();

    return GradeEntry.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> delete(String id) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await _client.from('grades').delete().eq('id', id).eq('user_id', userId);
  }
}
