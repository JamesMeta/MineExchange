import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/player.dart';

class SupabasePlayer {
  static final _client = Supabase.instance.client;

  /// Row ids found by [getPlayerId], by auth user id, so another account on the
  /// same page never gets the previous player's.
  final _playerIds = <String, int>{};

  /// Lookups still running, shared by everything that needs the id meanwhile.
  final _playerIdRequests = <String, Future<int>>{};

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

  /// The signed-in player's row id, or 0 if it could not be found. Asked from
  /// Supabase once per account, since it never changes.
  Future<int> getPlayerId() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0;
    }

    final knownId = _playerIds[user.id];
    if (knownId != null) return knownId;

    return _playerIdRequests[user.id] ??= _fetchPlayerId(user.id).whenComplete(
      () {
        _playerIdRequests.remove(user.id);
      },
    );
  }

  /// Failures return 0 and aren't remembered, so the next call tries again.
  Future<int> _fetchPlayerId(String userId) async {
    try {
      final response =
          await _client
              .from('users')
              .select('id')
              .eq('user_id', userId)
              .limit(1)
              .single();
      final id = response['id'] as int;
      _playerIds[userId] = id;
      return id;
    } catch (e) {
      developer.log('Error fetching player ID: $e');
      return 0;
    }
  }

  @visibleForTesting
  void forgetPlayerIds() {
    _playerIds.clear();
    _playerIdRequests.clear();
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
      final List<PriceVsTime> networthHistory =
          response.map<PriceVsTime>((entry) {
            return PriceVsTime(
              time: DateTime.parse(entry['created_at']),
              price: (entry['networth'] as num).roundToDouble(),
            );
          }).toList();

      // add the current net worth to the history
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
}
