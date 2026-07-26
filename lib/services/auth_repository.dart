import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';

class AuthFailure implements Exception {
  AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  AppUser? get currentUser;
  Future<AppUser> signIn({
    required String email,
    required String password,
    String? name,
  });
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> resetPassword({required String email});
  Future<void> signOut();
  Future<void> deleteAccount();
  Future<void> updateProfileName(String name);
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  static String _pwdCacheKey(String email) =>
      'auth_pwd_${email.trim().toLowerCase()}';

  Future<void> _rememberPassword(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pwdCacheKey(email), password);
  }

  @override
  AppUser? get currentUser {
    final user = _client.auth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': name.trim()},
      );
      final user = response.user;
      if (user == null) {
        throw AuthFailure('Account could not be created. Please try again.');
      }

      if (_client.auth.currentSession == null) {
        try {
          await _client.auth.signInWithPassword(
            email: email.trim(),
            password: password,
          );
        } on AuthException {
          throw AuthFailure(
            'Account created. Disable "Confirm email" in Supabase '
            '(Authentication → Providers → Email), then sign in.',
          );
        }
      }

      if (_client.auth.currentSession == null) {
        throw AuthFailure(
          'Account created, but no session. Disable Confirm email in Supabase, then sign in.',
        );
      }

      await _rememberPassword(email, password);
      return _mapUser(_client.auth.currentUser ?? user);
    } on AuthFailure {
      rethrow;
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } catch (_) {
      throw AuthFailure('Something went wrong. Please try again.');
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
    String? name,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw AuthFailure('Invalid email or password.');
      }

      final trimmedName = name?.trim();
      if (trimmedName != null && trimmedName.isNotEmpty) {
        await _client.auth.updateUser(
          UserAttributes(data: {'full_name': trimmedName}),
        );
        await _rememberPassword(email, password);
        return AppUser(
          id: user.id,
          name: trimmedName,
          email: user.email ?? email.trim(),
          createdAt: _resolveCreatedAt(user.createdAt),
        );
      }

      await _rememberPassword(email, password);
      return _mapUser(user);
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } catch (_) {
      throw AuthFailure('Unable to sign in. Try again.');
    }
  }

  @override
  Future<void> resetPassword({required String email}) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      await _client.auth.resetPasswordForEmail(normalizedEmail);
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } catch (_) {
      throw AuthFailure('Could not send reset email. Please try again.');
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _client.rpc('delete_own_account');
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    } on PostgrestException catch (error) {
      throw AuthFailure(
        error.message.contains('Could not find the function')
            ? 'Delete account is not set up yet. Run delete_own_account.sql in Supabase.'
            : error.message,
      );
    } catch (e) {
      if (e is AuthFailure) rethrow;
      throw AuthFailure('Could not delete account. Please try again.');
    }
  }

  @override
  Future<void> updateProfileName(String name) async {
    try {
      await _client.auth.updateUser(
        UserAttributes(data: {'full_name': name.trim()}),
      );
      final userId = _client.auth.currentUser?.id;
      if (userId != null) {
        await _client
            .from('users')
            .update({'name': name.trim()})
            .eq('id', userId);
      }
    } on AuthException catch (error) {
      throw AuthFailure(error.message);
    }
  }

  AppUser _mapUser(User user) {
    final metadata = user.userMetadata ?? {};
    final fullName = (metadata['full_name'] as String?)?.trim();
    final dynamic createdAtRaw = user.createdAt;
    return AppUser(
      id: user.id,
      name: fullName?.isNotEmpty == true
          ? fullName!
          : user.email?.split('@').first ?? 'Student',
      email: user.email ?? '',
      createdAt: _resolveCreatedAt(createdAtRaw),
    );
  }

  DateTime _resolveCreatedAt(dynamic createdAtRaw) {
    if (createdAtRaw is DateTime) {
      return createdAtRaw;
    }
    if (createdAtRaw is String) {
      return DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
