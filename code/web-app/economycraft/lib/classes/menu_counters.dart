import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/foundation.dart';

/// The counts shown in every screen's menu.
final MenuCounters menuCounters = MenuCounters();

/// Things that need the player's attention. Shared by every screen's menu, so
/// the counts stay up while a newly opened screen reloads them.
class MenuCounters extends ChangeNotifier {
  int? _ordersToDeliver;
  int? _loansBehind;

  /// Goes up with every refresh, so that a slow answer can't replace the
  /// answer to a later one.
  int _latestRefresh = 0;

  /// Orders the player still has to deliver, or null if unknown.
  int? get ordersToDeliver => _ordersToDeliver;

  /// The player's loans with missed payments, or null if unknown.
  int? get loansBehind => _loansBehind;

  Future<void> refresh() async {
    final refresh = ++_latestRefresh;
    final (ordersToDeliver, loansBehind) =
        await (
          SupabaseHelper.order.countOrdersToDeliver(),
          SupabaseHelper.loan.countLoansWithMissedPayments(),
        ).wait;
    if (refresh != _latestRefresh) return;
    _update(ordersToDeliver, loansBehind);
  }

  /// Forgets the counts, so the next player to log in doesn't see them.
  void clear() {
    _latestRefresh++;
    _update(null, null);
  }

  void _update(int? ordersToDeliver, int? loansBehind) {
    _ordersToDeliver = ordersToDeliver;
    _loansBehind = loansBehind;
    notifyListeners();
  }
}
