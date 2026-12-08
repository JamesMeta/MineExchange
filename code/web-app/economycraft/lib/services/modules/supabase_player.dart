import 'package:economycraft/classes/price_vs_time.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/player.dart';
import 'package:web/web.dart';

class SupabasePlayer {
  static final _client = Supabase.instance.client;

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
              .select("*")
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

  Future<void> updateUserAddress(String address) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return;
    }

    try {
      await _client
          .from('users')
          .update({'delivery_address': address})
          .eq('user_id', user.id);
    } catch (e) {
      developer.log('Error updating user address: $e');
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
        .select()
        .eq('id', rowId)
        .limit(1)
        .single()
        .then((response) {
          if (response.isEmpty) {
            throw Exception('User not found');
          }
          return Player(
            id: response['id'] ?? 0,
            name: response['minecraft_username'] ?? '',
            deliveryAddress: response['delivery_address'] ?? '',
            avatarUrl: response['avatar_url'] ?? '',
            ai: response['ai'] ?? false,
            money: response['money']?.toDouble() ?? 0.0,
            createdAt: DateTime.parse(response['created_at'] ?? ''),
          );
        });
  }

  Future<double> getUserBalance() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0.0;
    }

    try {
      final response =
          await _client
              .from('users')
              .select('money')
              .eq('user_id', user.id)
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
      final response = await _client.from('users').select();
      if (response.isEmpty) {
        return [];
      }
      final List<Player> players =
          response.map<Player>((player) {
            return Player(
              id: player['id'] ?? 0,
              name: player['minecraft_username'] ?? '',
              deliveryAddress: player['delivery_address'] ?? '',
              avatarUrl: player['avatar_url'] ?? '',
              ai: player['ai'] ?? false,
              money: player['money']?.toDouble() ?? 0.0,
              createdAt: DateTime.parse(player['created_at'] ?? ''),
            );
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

  Future<double> getPlayerAssetEvaluation(int playerId) async {
    try {
      final shareEvaluations = await _client
          .from('shares')
          .select('company_share:share_id (value)')
          .eq('user_id', playerId);

      double totalEvaluation = 0.0;

      for (var evaluation in shareEvaluations) {
        final companyShare = evaluation['company_share'];
        totalEvaluation += companyShare['value']?.toDouble() ?? 0.0;
      }
      return totalEvaluation;
    } catch (e) {
      developer.log('Error fetching player asset evaluation: $e');
      return 0.0;
    }
  }

  Future<double> getUsersAssetEvaluation() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0.0;
    }
    try {
      final userRowId = await getPlayerId();
      final shareEvaluations = await _client
          .from('shares')
          .select('company_share:share_id (value)')
          .eq('user_id', userRowId);

      double totalEvaluation = 0.0;
      for (var evaluation in shareEvaluations) {
        final companyShare = evaluation['company_share'];
        totalEvaluation += companyShare['value']?.toDouble() ?? 0.0;
      }
      return totalEvaluation;
    } catch (e) {
      developer.log('Error fetching player asset evaluation: $e');
      return 0.0;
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

  Future<double> getUsersAssetEvaluationForUserRowId(int userRowId) async {
    try {
      final shareEvaluations = await _client
          .from('shares')
          .select('company_share:share_id (value)')
          .eq('user_id', userRowId);

      double totalEvaluation = 0.0;
      for (var evaluation in shareEvaluations) {
        final companyShare = evaluation['company_share'];
        totalEvaluation += companyShare['value']?.toDouble() ?? 0.0;
      }
      return totalEvaluation;
    } catch (e) {
      developer.log('Error fetching player asset evaluation: $e');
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

  //TODO update to subtract Loans
  Future<List<PriceVsTime>> getNetworthvsTimeForUserRowId(int userRowId) async {
    try {
      final response = await _client
          .from('networth_history')
          .select()
          .eq('user_id', userRowId)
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
              price: entry['networth']?.toDouble().roundToDouble() ?? 0.0,
            );
          }).toList();

      // add the current net worth to the history
      final currentNetworth =
          await getUsersAssetEvaluationForUserRowId(userRowId) +
          await getUserBalanceForUserRowId(userRowId);
      networthHistory.add(
        PriceVsTime(time: DateTime.now(), price: currentNetworth),
      );

      networthHistory.sort((a, b) => a.time.compareTo(b.time)); // Sort by time
      return networthHistory;
    } catch (e) {
      developer.log('Error fetching net worth history: $e');
      return [];
    }
  }

  //TODO update to subtract Loans
  Future<Map<String, double>> getUsersNetworthBreakdown(int userRowId) async {
    try {
      final shareEvaluations = await _client
          .from('shares')
          .select(
            '*, company_share:share_id (value), companies:company_id (name)',
          )
          .eq('user_id', userRowId);

      final Map<String, double> NetworthBreakdown = {};

      for (var evaluation in shareEvaluations) {
        final shareValue = evaluation['company_share']['value'] ?? 0.0;
        final companyName = evaluation['companies']['name'] ?? "Unknown";

        NetworthBreakdown.update(
          companyName,
          (existingValue) => existingValue + shareValue,
          ifAbsent: () => shareValue,
        );
      }

      final currentBalance = await getUserBalanceForUserRowId(userRowId);

      NetworthBreakdown.update(
        'Cash',
        (existingValue) => existingValue + currentBalance,
        ifAbsent: () => currentBalance,
      );

      return NetworthBreakdown;
    } catch (e) {
      developer.log('Error fetching player asset evaluation: $e');
      return {};
    }
  }

  // Take last 4 weeks and divide by 4
  Future<double?> calculateUsersAvgWeeklyIncome() async {
    final userRowId = await getPlayerId();

    final now = DateTime.now();
    final fourWeeksAgo =
        now.subtract(const Duration(days: 28)).toIso8601String();

    try {
      //Revenue from orders

      final responseOrders = await _client
          .from('orders')
          .select(
            '*, companies:company_id!inner(*)',
          ) // Select order fields and embed company details if needed
          .eq(
            'companies.user_id',
            userRowId,
          ) // Filter orders by the company's owner
          .gte(
            'created_at',
            fourWeeksAgo,
          ); // Filter for orders within the last 4 weeks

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
        includeEntryDate(order['created_at']);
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

      //Revenue from dividends

      final responseDividends = await _client
          .from('dividend_history')
          .select('dividend_payout, created_at')
          .eq("user_id", userRowId)
          .gte('created_at', fourWeeksAgo);

      for (var dividend in responseDividends) {
        includeEntryDate(dividend['created_at']);
        final payment = dividend['dividend_payout'];
        if (payment is num) revenue += payment.toDouble();
      }

      if (earliestEntry == null) return 0;

      final elapsed =
          now.difference(earliestEntry!).inMicroseconds /
          Duration.microsecondsPerDay /
          7;
      final weeksOfData = elapsed.clamp(0, 4).toDouble();
      if (weeksOfData == 0) return 0;

      return revenue / weeksOfData;
    } catch (e) {
      developer.log('Error fetching player weekly income: $e');
      return null;
    }
  }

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

  Future<bool> isUserSignupComplete() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return false;
      }

      final response =
          await _client
              .from('users')
              .select('account_setup_complete')
              .eq('user_id', user.id)
              .limit(1)
              .single();

      if (response.isEmpty) {
        return false;
      }

      return response['account_setup_complete'] as bool? ?? false;
    } catch (e) {
      developer.log('Error checking if user signup is complete: $e');
      return false;
    }
  }

  //TODO: Implement caching logic for signup completion status
  Future<bool> getCachedOrFetchSignupComplete() async {
    final bool? response =
        window.localStorage.getItem('signup_complete') == 'true';

    if (response != null) {
      return response;
    } else {
      final bool isComplete = await isUserSignupComplete();
      window.localStorage.setItem('signup_complete', isComplete.toString());
      return isComplete;
    }
  }
}
