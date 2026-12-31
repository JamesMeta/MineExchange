import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/player.dart';

class SupabasePlayer {
  static final _client = Supabase.instance.client;

  /// Columns for a full [Player] row, including the linked colony row.
  /// Reuse inside other selects for joined users, e.g. `seller:seller_id($playerSelect)`.
  static const playerSelect = '*, linked_colony_details:linked_colony(*)';

  //Player modal data plus email
  Future<Map<String, dynamic>> getUserData() async {
    final user = _client.auth.currentUser;
    final email = user?.email;
    if (user == null) {
      return {};
    }
    developer.log('User ID: ${user.id}');

    try {
      final response =
          await _client
              .from('users')
              .select(playerSelect)
              .eq("user_id", user.id)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return {};
      }
      response['email'] = email;
      return response;
    } catch (e) {
      developer.log('Error fetching user data: $e');
      return {};
    }
  }

  Future<String> getUserDeliveryAddress() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return '';
    }

    try {
      final response =
          await _client
              .from('users')
              .select('delivery_address')
              .eq('user_id', user.id)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return '';
      }
      return response['delivery_address'];
    } catch (e) {
      developer.log('Error fetching user delivery address: $e');
      return '';
    }
  }

  Future<Player> getUserByRowId(rowId) async {
    return await _client
        .from('users')
        .select(playerSelect)
        .eq('id', rowId)
        .limit(1)
        .single()
        .then((response) {
          if (response.isEmpty) {
            throw Exception('User not found');
          }
          return Player.fromMap(response);
        });
  }

  /// The player's cash, or null if it could not be loaded.
  Future<double?> getUserBalance() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final response =
          await _client
              .from('users')
              .select('money')
              .eq('user_id', user.id)
              .limit(1)
              .single();
      return (response['money'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      developer.log('Error fetching user balance: $e');
      return null;
    }
  }

  Future<double> getUserBalanceForUserRowId(int userRowId) async {
    try {
      final response =
          await _client
              .from('users')
              .select('money')
              .eq('id', userRowId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return 0.0;
      }
      return response['money']?.toDouble() ?? 0.0;
    } catch (e) {
      developer.log('Error fetching user balance: $e');
      return 0.0;
    }
  }

  Future<List<Player>> getAllPlayers() async {
    try {
      final response = await _client.from('users').select(playerSelect);
      if (response.isEmpty) {
        return [];
      }
      final List<Player> players =
          response.map<Player>((player) {
            return Player.fromMap(player);
          }).toList();
      return players;
    } catch (e) {
      developer.log('Error fetching all players: $e');
      return [];
    }
  }

  Future<String> getUserName() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return '';
    }

    try {
      final response =
          await _client
              .from('users')
              .select('minecraft_username')
              .eq('user_id', user.id)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return '';
      }
      return response['minecraft_username'] ?? '';
    } catch (e) {
      developer.log('Error fetching user name: $e');
      return '';
    }
  }

  Future<String> getUserAvatar() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return '';
    }

    try {
      final response =
          await _client
              .from('users')
              .select('avatar_url')
              .eq('user_id', user.id)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return '';
      }
      return response['avatar_url'] ?? '';
    } catch (e) {
      developer.log('Error fetching user avatar: $e');
      return '';
    }
  }

  Future<double> getUsersOwedAmount() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0.0;
    }
    try {
      final userRowId = await getPlayerId();
      final response = await _client
          .from("loans")
          .select('principal')
          .eq('user_id', userRowId);

      double totalOwed = 0.0;
      for (var loan in response) {
        totalOwed += loan['principal']?.toDouble() ?? 0.0;
      }
      return totalOwed;
    } catch (e) {
      developer.log('Error fetching user owed amount: $e');
      return 0.0;
    }
  }

  Future<int> getPlayerId() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0;
    }

    try {
      final response =
          await _client
              .from('users')
              .select('id')
              .eq('user_id', user.id)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return 0;
      }
      return response['id'];
    } catch (e) {
      developer.log('Error fetching player ID: $e');
      return 0;
    }
  }

  Future<String> getPlayerNameByUserRowID(int userRowId) async {
    try {
      final response =
          await _client
              .from('users')
              .select('minecraft_username')
              .eq('id', userRowId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return '';
      }
      return response['minecraft_username'] ?? '';
    } catch (e) {
      developer.log('Error fetching player name by user row ID: $e');
      return '';
    }
  }

  /// The player's cash minus what they still owe on loans, or null if it could
  /// not be loaded.
  Future<double?> getCurrentNetworthForUserRowId(int userRowId) async {
    try {
      final response =
          await _client
              .from('users')
              .select('money, loans!user_id(principal)')
              .eq('id', userRowId)
              .single();

      final money = (response['money'] as num?)?.toDouble() ?? 0.0;
      var debt = 0.0;
      for (final loan in response['loans'] as List) {
        final principal = (loan['principal'] as num?)?.toDouble() ?? 0.0;
        // 0 or less means the loan is paid off.
        if (principal > 0) debt += principal;
      }
      return money - debt;
    } catch (e) {
      developer.log('Error fetching current net worth: $e');
      return null;
    }
  }

  Future<List<PriceVsTime>> getNetworthvsTimeForUserRowId(int userRowId) async {
    try {
      final response = await _client
          .from('networth_history')
          .select()
          .eq('user_id', userRowId)
          .not('networth', 'is', null)
          .order('created_at', ascending: false)
          .limit(60);
      if (response.isEmpty) {
        developer.log('No net worth history found for user ID: $userRowId');
        return [];
      }
      final List<PriceVsTime> networthHistory =
          response.map<PriceVsTime>((entry) {
            return PriceVsTime(
              time: DateTime.parse(entry['created_at']),
              price: (entry['networth'] as num).roundToDouble(),
            );
          }).toList();

      // add the current net worth to the history
      // TODO: Rerun schema/functions/networth_history.sql in Supabase. Until
      // then new saved points are cash only, but this one subtracts loans.
      final currentNetworth = await getCurrentNetworthForUserRowId(userRowId);
      if (currentNetworth != null) {
        networthHistory.add(
          PriceVsTime(time: DateTime.now(), price: currentNetworth),
        );
      }

      networthHistory.sort((a, b) => a.time.compareTo(b.time)); // Sort by time
      return networthHistory;
    } catch (e) {
      developer.log('Error fetching net worth history: $e');
      return [];
    }
  }

  /// Average weekly income over the last 4 weeks. Players with less history are
  /// averaged over the weeks they have, but never less than one: otherwise a
  /// single recent sale would count as many times its value.
  Future<double?> calculateUsersAvgWeeklyIncome() async {
    final userRowId = await getPlayerId();

    final now = DateTime.now();
    final fourWeeksAgo =
        now.subtract(const Duration(days: 28)).toIso8601String();

    try {
      //Revenue from sales, before tax. Counts once the buyer has received it.

      final responseOrders = await _client
          .from('orders')
          .select('payment, completed_at')
          .eq('seller_id', userRowId)
          .eq('received', true)
          .gte('completed_at', fourWeeksAgo);

      double revenue = 0;
      DateTime? earliestEntry;

      void includeEntryDate(dynamic value) {
        final date = DateTime.tryParse(value?.toString() ?? '');
        if (date != null &&
            (earliestEntry == null || date.isBefore(earliestEntry!))) {
          earliestEntry = date;
        }
      }

      for (var order in responseOrders) {
        includeEntryDate(order['completed_at']);
        final payment = order['payment'];
        if (payment is num) revenue += payment.toDouble();
      }

      //Revenue from taxes

      final responseTaxes = await _client
          .from('company_history')
          .select('*, companies:company_id!inner(*)')
          .eq('companies.user_id', userRowId)
          .gte('created_at', fourWeeksAgo);

      for (var tax in responseTaxes) {
        includeEntryDate(tax['created_at']);
        final payment = tax['tax_revenue'];
        if (payment is num) revenue += payment.toDouble();
      }

      if (earliestEntry == null) return 0;

      final elapsed =
          now.difference(earliestEntry!).inMicroseconds /
          Duration.microsecondsPerDay /
          7;
      final weeksOfData = elapsed.clamp(1, 4).toDouble();

      return revenue / weeksOfData;
    } catch (e) {
      developer.log('Error fetching player weekly income: $e');
      return null;
    }
  }

  /// Makes the current player a member of [colonyId] by setting their
  /// `linked_colony`. Returns true if the change was saved.
  Future<bool> setLinkedColony(int colonyId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      final response =
          await _client
              .from('users')
              .update({'linked_colony': colonyId})
              .eq('user_id', user.id)
              .select('linked_colony')
              .maybeSingle();

      return response?['linked_colony'] == colonyId;
    } catch (e) {
      developer.log('Error setting linked colony: $e');
      return false;
    }
  }

  Future<bool?> isAutomaticOrderFulfillmentEnabled() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      final response =
          await _client
              .from("users")
              .select("automatic_order_fulfillment")
              .eq("id", userRowId)
              .limit(1)
              .maybeSingle();

      if (response != null && response.isNotEmpty) {
        return response['automatic_order_fulfillment'] == true;
      }
      return false;
    } catch (e) {
      developer.log('Error fetching automatic order fulfillment $e');
      return null;
    }
  }

  Future<bool?> updateAutomaticOrderFulfillment(bool newValue) async {
    try {
      final userRowId = await getPlayerId();
      if (userRowId == 0) return null;

      final response =
          await _client
              .from("users")
              .update({"automatic_order_fulfillment": newValue})
              .eq("id", userRowId)
              .select("automatic_order_fulfillment")
              .maybeSingle();

      return response?['automatic_order_fulfillment'] == newValue;
    } catch (e) {
      developer.log('Error setting automatic order fulfillment $e');
      return null;
    }
  }

  Future<bool?> updatePlayerBalance(double newBalance) async {
    try {
      final userRowId = await getPlayerId();
      if (userRowId == 0) return null;

      final response =
          await _client
              .from("users")
              .update({"money": newBalance})
              .eq("id", userRowId)
              .select("money")
              .maybeSingle();

      return response?['money'] == newBalance;
    } catch (e) {
      developer.log('Error updating balance $e');
      return null;
    }
  }
}
