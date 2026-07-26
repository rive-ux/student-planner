import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class ProfileService {
  ProfileService([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<UserProfile?> load() async {
    final userId = _userId;
    if (userId == null) return null;

    final response = await _client
        .from('users')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return null;
    return UserProfile.fromJson(Map<String, dynamic>.from(response));
  }

  /// Ensures a public.users row exists (trigger may lag / fail).
  Future<UserProfile> ensureExists({String? name}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final existing = await load();
    final resolvedName = (name?.trim().isNotEmpty == true)
        ? name!.trim()
        : (user.userMetadata?['full_name'] as String?)?.trim().isNotEmpty == true
            ? user.userMetadata!['full_name'] as String
            : user.email?.split('@').first ?? 'Student';

    // Only create the row if missing. Name updates belong in update() only;
    // calling update() here caused infinite recursion when the name changed.
    if (existing != null) {
      return existing;
    }

    final response = await _client
        .from('users')
        .upsert({
          'id': user.id,
          'email': user.email ?? '',
          'name': resolvedName,
        })
        .select()
        .single();

    await _client.from('user_settings').upsert({'user_id': user.id});

    return UserProfile.fromJson(Map<String, dynamic>.from(response));
  }

  Future<UserProfile> update({
    String? name,
    String? fieldOfStudy,
    String? profilePhoto,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await ensureExists(name: name);

    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (fieldOfStudy != null) payload['field_of_study'] = fieldOfStudy.trim();
    if (profilePhoto != null) payload['profile_photo'] = profilePhoto;

    if (payload.isEmpty) {
      final current = await load();
      if (current == null) {
        throw Exception('Profile not found');
      }
      return current;
    }

    final response = await _client
        .from('users')
        .update(payload)
        .eq('id', userId)
        .select()
        .single();

    return UserProfile.fromJson(Map<String, dynamic>.from(response));
  }
}
