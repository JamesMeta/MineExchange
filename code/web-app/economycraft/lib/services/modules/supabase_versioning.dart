import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class SupabaseVersioning {
  static final _client = Supabase.instance.client;

  static const Duration _timeout = Duration(seconds: 8);

  /// The version players should be using, or null if it could not be checked.
  Future<String?> getCurrentVersion() async {
    try {
      final response = await _client
          .from('app_version')
          .select('version')
          .eq('id', 1)
          .single()
          .timeout(_timeout);
      return response['version'] as String?;
    } catch (e) {
      developer.log('Error fetching current version: $e');
      return null;
    }
  }
}
