import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/classes/modals/order.dart';

class SupabaseHome {
  static final _client = Supabase.instance.client;

  /// The player's net worth history, oldest first, ending with their current
  /// net worth. New players have only that. Null if it could not be loaded.
  Future<List<PriceVsTime>?> getNetworthvsTime() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      if (userRowId == 0) return null;
      final response = await _client
          .from('networth_history')
          .select()
          .eq('user_id', userRowId)
          .not('networth', 'is', null)
          .order('created_at', ascending: false);
      final List<PriceVsTime> networthHistory =
          response.map<PriceVsTime>((entry) {
            final String rounded = entry['networth'].toStringAsFixed(2);

            return PriceVsTime(
              time: DateTime.parse(entry['created_at']),
              price: double.parse(rounded),
            );
          }).toList();

      // add the current net worth to the history
      final currentNetworth = await SupabaseHelper.player
          .getCurrentNetworthForUserRowId(userRowId);
      if (currentNetworth == null) {
        // Without any history there is nothing left to show.
        if (networthHistory.isEmpty) return null;
      } else {
        networthHistory.add(
          PriceVsTime(time: DateTime.now(), price: currentNetworth),
        );
      }

      networthHistory.sort((a, b) => a.time.compareTo(b.time)); // Sort by time
      return networthHistory;
    } catch (e) {
      developer.log('Error fetching net worth history: $e');
      return null;
    }
  }

  Future<List<Order>> getOrdersForUsersCompanies() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return [];
    }
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      final companies = await SupabaseHelper.company.getCompaniesByUser();
      if (companies.isEmpty) {
        developer.log('No companies found for user ID: $userRowId');
        return [];
      }

      final List<Future<List<Order>?>> futures =
          companies.map((company) {
            return SupabaseHelper.order.getOrdersUserIsSeller();
          }).toList();

      final List<List<Order>?> nestedOrders = await Future.wait(futures);

      // Flatten the list of lists
      final List<Order> orders =
          nestedOrders.expand((list) => list ?? <Order>[]).toList();

      return orders;
    } catch (e) {
      developer.log('Error fetching orders for user\'s companies: $e');
      return [];
    }
  }
}
