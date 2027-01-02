import 'package:economycraft/app_version.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/foundation.dart';

/// Decides whether this build is too old to use, without asking the server on
/// every page change.
abstract final class AppVersionCheck {
  static const Duration _interval = Duration(minutes: 5);

  /// When the player was last let in, or null if that hasn't happened yet.
  static DateTime? _lastPassed;

  /// True only if the server names another version. A failed check lets the
  /// player in, and is tried again after [_interval] like a passed one.
  static Future<bool> isOutOfDate() async {
    final lastPassed = _lastPassed;
    if (lastPassed != null &&
        DateTime.now().difference(lastPassed) < _interval) {
      return false;
    }

    final version = await SupabaseHelper.versioning.getCurrentVersion();
    if (version != null && version != appVersion) {
      _lastPassed = null;
      return true;
    }
    _lastPassed = DateTime.now();
    return false;
  }

  @visibleForTesting
  static void reset() => _lastPassed = null;
}
