import 'dart:convert';
import 'dart:developer' as developer;

import 'package:economycraft/classes/account_setup_progress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart';

/// Authentication, signup and account setup calls, including the browser
/// cache used by the router to skip setup checks.
class SupabaseLogin {
  static final _client = Supabase.instance.client;

  /// How long the router waits for the setup check before giving up on it.
  static const Duration _signupCheckTimeout = Duration(seconds: 8);

  //These are the names of all players that have joined the server, not just users that have logged into the web app.
  Future<List<String>?> getAllJoinedPlayerNames() async {
    try {
      final response = await _client
          .from('server_joins')
          .select('minecraft_username');

      if (response.isEmpty) {
        return [];
      }

      return response
          .map<String>((player) => player['minecraft_username'] ?? '')
          .toList();
    } catch (e) {
      developer.log('Error fetching all joined player names: $e');
      return null;
    }
  }

  /// Registers a new user account with [email] and [password].
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    return _client.auth.signUp(email: email, password: password);
  }

  /// Signs in an existing user with [email] and [password].
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Signs the current user out. Returns `false` if Supabase rejects the call.
  Future<bool> signOut() async {
    try {
      await _client.auth.signOut();
      return true;
    } catch (e) {
      developer.log('Error signing out: $e');
      return false;
    }
  }

  /// Whether the player finished account setup, or null if that could not be
  /// checked. A player without a row has not finished it.
  Future<bool?> isUserSignupComplete() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return false;
      }

      final response = await _client
          .from('users')
          .select('account_setup_complete')
          .eq('user_id', user.id)
          .limit(1)
          .maybeSingle()
          .timeout(_signupCheckTimeout);

      return response?['account_setup_complete'] as bool? ?? false;
    } catch (e) {
      developer.log('Error checking if user signup is complete: $e');
      return null;
    }
  }

  /// Browser storage key for the setup-complete flag, scoped to the signed in
  /// user so another account on the same browser never inherits it.
  String? _signupCompleteKey() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return 'signup_complete_${user.id}';
  }

  /// Only a cached `true` is trusted, since setup can't be undone once
  /// complete. Anything else is checked against Supabase so a user who
  /// finished setup on another browser isn't sent through it again. Returns
  /// null if that check failed.
  Future<bool?> getCachedOrFetchSignupComplete() async {
    final key = _signupCompleteKey();
    if (key == null) return false;

    if (window.localStorage.getItem(key) == 'true') {
      return true;
    }

    final isComplete = await isUserSignupComplete();
    if (isComplete == true) {
      window.localStorage.setItem(key, 'true');
    }
    return isComplete;
  }

  /// Saves whether account setup is finished. Returns true only if the change
  /// was saved, and caches it for the router only then.
  Future<bool> setSignupComplete(bool isComplete) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      final response =
          await _client
              .from('users')
              .update({'account_setup_complete': isComplete})
              .eq('user_id', user.id)
              .select('account_setup_complete')
              .maybeSingle();
      if (response?['account_setup_complete'] != isComplete) {
        developer.log('Error setting signup complete: no player was updated');
        return false;
      }

      window.localStorage.setItem(
        'signup_complete_${user.id}',
        isComplete.toString(),
      );
      return true;
    } catch (e) {
      developer.log('Error setting signup complete: $e');
      return false;
    }
  }

  // ── Account setup progress cache ───────────────────────────────────────────

  /// Browser storage key, scoped to the signed in user.
  String? _accountSetupProgressKey() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return 'account_setup_progress_${user.id}';
  }

  /// Returns the saved setup progress, or null if none (or it is unreadable).
  AccountSetupProgress? getCachedAccountSetupProgress() {
    final key = _accountSetupProgressKey();
    if (key == null) return null;

    final cached = window.localStorage.getItem(key);
    if (cached == null) return null;

    try {
      final json = jsonDecode(cached) as Map<String, dynamic>;
      return AccountSetupProgress.fromJson(json);
    } catch (e) {
      developer.log('Error reading cached account setup progress: $e');
      window.localStorage.removeItem(key);
      return null;
    }
  }

  void cacheAccountSetupProgress(AccountSetupProgress progress) {
    final key = _accountSetupProgressKey();
    if (key == null) return;
    window.localStorage.setItem(key, jsonEncode(progress.toJson()));
  }

  void clearCachedAccountSetupProgress() {
    final key = _accountSetupProgressKey();
    if (key == null) return;
    window.localStorage.removeItem(key);
  }

  Future<bool?> setMinecraftUsername(String username) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      await _client
          .from('users')
          .update({'minecraft_username': username})
          .eq('user_id', user.id);
      return true;
    } catch (e) {
      developer.log('Error setting Minecraft username: $e');
      return false;
    }
  }

  Future<void> enableNotifications() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return;
    }

    try {
      await _client
          .from('users')
          .update({'notifications_enabled': true})
          .eq('user_id', user.id);
    } catch (e) {
      developer.log('Error enabling notifications: $e');
    }
  }

  /// Turns notifications on or off. Returns true if the new value was saved,
  /// or null if the update failed.
  Future<bool?> setNotificationsEnabled(bool newValue) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final response =
          await _client
              .from('users')
              .update({'notifications_enabled': newValue})
              .eq('user_id', user.id)
              .select('notifications_enabled')
              .maybeSingle();

      return response?['notifications_enabled'] == newValue;
    } catch (e) {
      developer.log('Error setting notifications enabled: $e');
      return null;
    }
  }

  Future<bool?> createNewPlayer() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final response =
          await _client.from('users').insert({
            'user_id': user.id,
            'money': 0.0,
            'account_setup_complete': false,
          }).select();

      if (response == null || response.isEmpty) {
        return false;
      }
      return true;
    } catch (e) {
      developer.log('Error creating new player: $e');
      return null;
    }
  }
}
