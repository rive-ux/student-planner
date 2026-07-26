import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/course.dart';

class CourseService {
  CourseService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<List<Course>> load() async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _client
        .from('courses')
        .select()
        .eq('user_id', userId)
        .order('created_at');

    return (response as List)
        .map((row) => Course.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<Course> add(String name) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw Exception('Course name is required');
    }

    final response = await _client
        .from('courses')
        .insert({'user_id': userId, 'name': trimmed})
        .select()
        .single();

    return Course.fromJson(Map<String, dynamic>.from(response));
  }

  Future<List<Course>> replaceAll(List<String> names) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final cleaned = names
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList();

    await _client.from('courses').delete().eq('user_id', userId);

    if (cleaned.isEmpty) return [];

    final rows = cleaned
        .map((name) => {'user_id': userId, 'name': name})
        .toList();

    final response =
        await _client.from('courses').insert(rows).select();

    return (response as List)
        .map((row) => Course.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<Course> update(int id, String name) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _client
        .from('courses')
        .update({'name': name.trim()})
        .eq('id', id)
        .eq('user_id', userId)
        .select()
        .single();

    return Course.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> delete(int id) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await _client
        .from('courses')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }
}
