import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../models/user_profile.dart';
import '../services/auth_repository.dart';
import '../services/profile_service.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._repository) {
    currentUser = _repository.currentUser;
    _listenAuthChanges();
    if (currentUser != null) {
      loadProfile();
    }
  }

  final AuthRepository _repository;
  final ProfileService _profileService = ProfileService();

  AppUser? currentUser;
  UserProfile? profile;
  bool isLoading = false;
  String? errorMessage;

  String? get userId => currentUser?.id;

  void _listenAuthChanges() {
    try {
      Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
        final session = data.session;
        if (session?.user != null) {
          currentUser = AppUser(
            id: session!.user.id,
            name: (session.user.userMetadata?['full_name'] as String?)
                    ?.trim()
                    .isNotEmpty ==
                true
                ? session.user.userMetadata!['full_name'] as String
                : session.user.email?.split('@').first ?? 'Student',
            email: session.user.email ?? '',
            createdAt: DateTime.now(),
          );
          await loadProfile();
        } else {
          currentUser = null;
          profile = null;
        }
        notifyListeners();
      });
    } catch (_) {
      // Supabase may not be ready in some test contexts
    }
  }

  Future<void> loadProfile() async {
    try {
      profile = await _profileService.load();
      if (profile != null && currentUser != null) {
        currentUser = AppUser(
          id: profile!.id,
          name: profile!.name,
          email: profile!.email,
          createdAt: profile!.createdAt,
        );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  Future<void> login({
    required String email,
    required String password,
    String? name,
  }) async {
    await _runGuarded(() async {
      currentUser = await _repository.signIn(
        email: email,
        password: password,
        name: name,
      );
      await _profileService.ensureExists(name: name);
      await loadProfile();
    });
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    await _runGuarded(() async {
      currentUser = await _repository.signUp(
        name: name,
        email: email,
        password: password,
      );
      await Future.delayed(const Duration(milliseconds: 500));
      await _profileService.ensureExists(name: name);
      await loadProfile();
    });
  }

  Future<void> resetPassword({required String email}) async {
    await _runGuarded(() async {
      await _repository.resetPassword(email: email);
    });
  }

  Future<void> updateProfile({
    required String name,
    String? fieldOfStudy,
    String? profilePhoto,
  }) async {
    if (currentUser == null) return;

    await _runGuarded(() async {
      final updated = await _profileService.update(
        name: name,
        fieldOfStudy: fieldOfStudy,
        profilePhoto: profilePhoto,
      );
      profile = updated;
      await _repository.updateProfileName(name);
      currentUser = AppUser(
        id: updated.id,
        name: updated.name,
        email: updated.email,
        createdAt: updated.createdAt,
      );
    });
  }

  Future<void> updateProfileName(String name) async {
    await updateProfile(name: name);
  }

  Future<void> syncProfileNameFromStorage() async {
    await loadProfile();
  }

  Future<void> logout() async {
    await _repository.signOut();
    currentUser = null;
    profile = null;
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await _runGuarded(() async {
      await _repository.deleteAccount();
      currentUser = null;
      profile = null;
    });
  }

  Future<void> _runGuarded(Future<void> Function() operation) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await operation().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw AuthFailure(
            'Request timed out. Check your internet connection and try again.',
          );
        },
      );
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      rethrow;
    } catch (e) {
      errorMessage = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
