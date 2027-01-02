import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a database function did not complete, worked out from what calling it
/// threw.
class RpcRejection {
  /// Whether the database answered that it changed nothing. False if the reply
  /// was lost or came from a server in between, when the change may have been
  /// made.
  final bool isConfirmed;

  /// The reason the function gave in its error's hint, such as
  /// `insufficient_funds`. Null if it gave none.
  final String? reason;

  const RpcRejection._({required this.isConfirmed, this.reason});

  factory RpcRejection.fromError(Object error) {
    if (error is! PostgrestException || !_isDatabaseCode(error.code)) {
      return const RpcRejection._(isConfirmed: false);
    }
    return RpcRejection._(isConfirmed: true, reason: error.hint);
  }

  /// Database errors have a five-character code and PostgREST's own start with
  /// `PGRST`. Anything else is an HTTP status. Codes for a lost connection or
  /// a database shutting down don't say whether the change was made.
  static bool _isDatabaseCode(String? code) {
    if (code == null) return false;
    if (code.startsWith('PGRST')) return !code.startsWith('PGRST0');
    return code.length == 5 &&
        !code.startsWith('08') &&
        !code.startsWith('57P');
  }
}
