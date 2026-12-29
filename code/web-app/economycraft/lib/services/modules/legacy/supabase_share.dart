import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/classes/legacy/share.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/legacy/buy_order.dart';
import 'package:economycraft/classes/legacy/company_share.dart';
import 'package:economycraft/classes/legacy/company_info.dart';
import 'package:economycraft/classes/legacy/share_changes.dart';
import 'package:economycraft/classes/modals/player.dart';

class SupabaseShare {
  static final _client = Supabase.instance.client;

  Future<void> newCompanyStockOptions(userRowId, companyRowId) async {
    try {
      final response = await _client
          .from('company_share')
          .insert({
            'company_id': companyRowId,
            'value': 0.0,
            'number_of_shares': 1,
            'is_public': false,
          })
          .select('id');

      // add a stock for the user
      await _client.from('shares').insert({
        'user_id': userRowId,
        'company_id': companyRowId,
        'stake': 1.0,
        'purchased_price': 0.0,
        'sale_price': 0.0,
        'purchasable': false,
        'share_id': response[0]['id'],
      });
      developer.log(
        'New company stock options created for user ID: $userRowId',
      );
    } catch (e) {
      developer.log('Error creating new company stock options: $e');
    }
  }

  Future<bool> newBuyOrder(
    double maximumPrice,
    int quantity,
    DateTime expires,
    int companyShareId,
  ) async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      await _client.from("buy_orders").insert({
        "expires_at": expires.toIso8601String(),
        "company_share_id": companyShareId,
        "user_id": userRowId,
        "order_quantity": quantity,
        "maximum_share_price": maximumPrice,
      });

      return true;
    } catch (e) {
      developer.log("Error making new buy order: $e");
      return false;
    }
  }

  Future<bool> sellOrderPreCheck(int quantity, int shareId) async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      final response = await _client
          .from("shares")
          .select("*")
          .eq("user_id", userRowId)
          .eq("purchasable", false)
          .eq("share_id", shareId);

      developer.log(response.length.toString());
      return response.length >= quantity;
    } catch (e) {
      developer.log("error conducting preecheck $e");
      return false;
    }
  }

  Future<bool> newSellOrder(
    double Function(int x) f,
    int quantity,
    int shareId,
  ) async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      final response = await _client
          .from("shares")
          .select('''
          *,
          companies:company_id (
            id, name, avatar_url, reputation,
            evaluation, is_public, user_id, created_at,
            verified, visibility_factor, tax_rate, tax_income_daily, population
          ),
          company_share:share_id (
            id, value, number_of_shares, is_public
            )
        ''')
          .eq("user_id", userRowId)
          .eq("purchasable", false)
          .eq("share_id", shareId)
          .limit(quantity);

      final List<Share> shares =
          response.map<Share>((share) {
            final companyData = share['companies'];
            final companyShareData = share['company_share'];

            return Share(
              id: share['id'],
              createdAt: DateTime.parse(share['created_at']),
              companyId: share['company_id'],
              stake: share['stake'],
              purchasePrice: share['purchased_price'],
              value: companyShareData['value']?.toDouble() ?? 0.0,
              salePrice: share['sale_price'] ?? 0.0,
              purchasable: share['purchasable'],
              userId: share['user_id'],
              isPublic: companyShareData['is_public'] ?? false,
              numberOfShares: companyShareData['number_of_shares'] ?? 0,
              company:
                  companyData != null ? Company.fromMap(companyData) : null,
              companyShareId: companyShareData['id'],
            );
          }).toList();

      for (int i = 0; i < shares.length; i++) {
        final double price = f(i);
        shares[i].salePrice = price;
      }

      final isForSale = await makeSharesPurchasable(shares);

      return isForSale;
    } catch (e) {
      developer.log("unable to create sell order $e");
      return false;
    }
  }

  Future<List<BuyOrder>> getUserBuyOrders() async {
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();

      final response = await _client
          .from("buy_orders")
          .select("*")
          .eq("user_id", userRowId);

      final List<BuyOrder> buyOrders =
          response.map<BuyOrder>((buyOrder) {
            return BuyOrder(
              id: buyOrder["id"],
              createdAt: DateTime.parse(buyOrder["created_at"]),
              expiresAt: DateTime.parse(buyOrder["expires_at"]),
              companyShareId: buyOrder["company_share_id"],
              userId: buyOrder["user_id"],
              orderQuality: buyOrder["order_quantity"],
              maximumSharePrice: buyOrder["maximum_share_price"],
            );
          }).toList();

      return buyOrders;
    } catch (e) {
      developer.log("Error getting users buy orders: $e");
      return [];
    }
  }

  Future<bool> deleteBuyOrder(int buyOrderId) async {
    try {
      await _client.from("buy_orders").delete().eq("id", buyOrderId);
      return true;
    } catch (e) {
      developer.log("error deleting buy order $e");
      return false;
    }
  }

  Future<double> findCheapestShareForCompanyShareId(
    final companyShareId,
  ) async {
    try {
      final response =
          await _client
              .from("shares")
              .select("sale_price")
              .eq("share_id", companyShareId)
              .eq("purchasable", true)
              .order('sale_price', ascending: true)
              .limit(1)
              .maybeSingle();

      return response!["sale_price"];
    } catch (e) {
      developer.log("Error finding cheapest share: $e");
      return -1;
    }
  }

  Future<bool> makeSharesPurchasable(List<Share> shares) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }
    try {
      List<Future<void>> updateFutures = [];
      for (var share in shares) {
        updateFutures.add(
          _client
              .from('shares')
              .update({'purchasable': true, 'sale_price': share.salePrice})
              .eq('id', share.id),
        );
        developer.log('Share made purchasable: ${share.id}');
      }
      await Future.wait(updateFutures);
      developer.log('All shares made purchasable successfully');
      return true;
    } catch (e) {
      developer.log('Error making shares purchasable: $e');
      return false;
    }
  }

  Future<bool> makeSharesUnpurchasable(List<Share> shares) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }
    try {
      List<Future<void>> updateFutures = [];
      for (var share in shares) {
        updateFutures.add(
          _client
              .from('shares')
              .update({'purchasable': false})
              .eq('id', share.id),
        );
        developer.log('Share made unpurchasable: ${share.id}');
      }
      await Future.wait(updateFutures);
      developer.log('All shares made unpurchasable successfully');
      return true;
    } catch (e) {
      developer.log('Error making shares unpurchasable: $e');
      return false;
    }
  }

  Future<List<Share>> getSharesByUser() async {
    final userRowId = await SupabaseHelper.player.getPlayerId();

    try {
      // Fetch shares with company data in a single query using Supabase join
      final response = await _client
          .from('shares')
          .select('''
          *,
          companies:company_id (
            id, name, avatar_url, reputation,
            evaluation, is_public, user_id, created_at,
            verified, visibility_factor, tax_rate, tax_income_daily, population
          ),
          company_share:share_id (
            id, value, number_of_shares, is_public
            )
        ''')
          .eq('user_id', userRowId)
          .order('value', ascending: false, referencedTable: 'company_share');

      if (response.isEmpty) {
        return [];
      }

      final List<Share> shares =
          response.map<Share>((share) {
            final companyData = share['companies'];
            final companyShareData = share['company_share'];

            return Share(
              id: share['id'],
              createdAt: DateTime.parse(share['created_at']),
              companyId: share['company_id'],
              stake: share['stake'],
              purchasePrice: share['purchased_price'],
              value: companyShareData['value']?.toDouble() ?? 0.0,
              salePrice: share['sale_price'] ?? 0.0,
              purchasable: share['purchasable'],
              userId: share['user_id'],
              isPublic: companyShareData['is_public'] ?? false,
              numberOfShares: companyShareData['number_of_shares'] ?? 0,
              company:
                  companyData != null ? Company.fromMap(companyData) : null,
              companyShareId: companyShareData['id'],
            );
          }).toList();

      return shares;
    } catch (e) {
      developer.log('Error fetching shares by user ID: $e');
      return [];
    }
  }

  Future<bool> splitSharePrivate(int shareId, int numNewShares) async {
    try {
      await _client.rpc(
        'split_share_private',
        params: {'input_share_id': shareId, 'split_count': numNewShares},
      );
      developer.log(
        'Share split successfully: $shareId into $numNewShares shares',
      );
      return true;
    } catch (e) {
      developer.log('Error splitting share: $e');
      return false;
    }
  }

  Future<bool> splitSharePublic(int companyId, int splitFactor) async {
    try {
      await _client.rpc(
        'split_share_public',
        params: {'target_company_id': companyId, 'split_factor': splitFactor},
      );
      developer.log('Share split successfully: $companyId into public shares');
      return true;
    } catch (e) {
      developer.log('Error splitting share: $e');
      return false;
    }
  }

  Future<List<PriceVsTime>> getSharePriceHistory(int companyId) async {
    try {
      final originalShareId =
          await _client
              .from('company_share')
              .select('id, value')
              .eq('company_id', companyId)
              .limit(1)
              .single();
      if (originalShareId.isEmpty) {
        developer.log(
          'Error: Original share ID not found for company $companyId',
        );
        return [];
      }
      final response = await _client
          .from('share_history')
          .select()
          .eq('share_id', originalShareId['id'])
          .order('created_at', ascending: true);
      if (response.isEmpty) {
        return [];
      }
      final List<PriceVsTime> priceHistory =
          response.map<PriceVsTime>((price) {
            return PriceVsTime(
              time: DateTime.parse(price['created_at']),
              price: price['value']?.toDouble() ?? 0.0,
            );
          }).toList();

      // Add the current price to the history
      final currentPrice = originalShareId['value']?.toDouble() ?? 0.0;
      if (currentPrice > 0.0) {
        priceHistory.add(
          PriceVsTime(time: DateTime.now(), price: currentPrice),
        );
      }
      return priceHistory;
    } catch (e) {
      developer.log('Error fetching share price history: $e');
      return [];
    }
  }

  Future<List<PriceVsTime>> getCompanyPriceHistory(
    int companyId,
    double stake,
  ) async {
    try {
      final response = await _client
          .from('company_history')
          .select()
          .eq('company_id', companyId)
          .order('created_at', ascending: true);
      final companyResponse = await _client
          .from('companies')
          .select("evaluation")
          .eq('company_id', companyId);
      if (response.isEmpty || companyResponse.isEmpty) {
        return [];
      }
      final List<PriceVsTime> priceHistory =
          response.map<PriceVsTime>((price) {
            return PriceVsTime(
              time: DateTime.parse(price['created_at']),
              price: (price['evaluation']?.toDouble()) * stake ?? 0.0,
            );
          }).toList();
      return priceHistory;
    } catch (e) {
      developer.log('Error fetching company price history: $e');
      return [];
    }
  }

  Future<CompanyShare> getCompanyShareByCompanyId(int companyId) async {
    try {
      final responses = await _client
          .from('company_share')
          .select("*")
          .eq('company_id', companyId)
          .limit(1);
      if (responses.isEmpty) {
        throw Exception('No original share found for company ID: $companyId');
      }
      final companyShareData = responses[0];
      return CompanyShare(
        id: companyShareData['id'],
        companyId: companyShareData['company_id'],
        value: companyShareData['value']?.toDouble() ?? 0.0,
        numberOfShares: companyShareData['number_of_shares'] ?? 0,
        isPublic: companyShareData['is_public'] ?? false,
      );
    } catch (e) {
      developer.log('Error fetching company share by company ID: $e');
      throw Exception('Failed to fetch company share: $e');
    }
  }

  Future<List<Share>> getForSaleSharesByCompanyId(int companyId) async {
    try {
      final response = await _client
          .from('shares')
          .select('''
          *,
          company_share:share_id (
            id, value, number_of_shares, is_public
            )
        ''')
          .eq('company_id', companyId)
          .eq('purchasable', true)
          .order('value', ascending: false, referencedTable: 'company_share');
      if (response.isEmpty) {
        return [];
      }

      final Company? company = await SupabaseHelper.company.getCompanyById(
        companyId,
      );
      if (company == null) {
        developer.log('Error: Company not found for ID: $companyId');
        return [];
      }

      final List<Share> shares = await Future.wait(
        response.map<Future<Share>>((share) async {
          final companyShareData = share['company_share'];
          return Share(
            id: share['id'],
            createdAt: DateTime.parse(share['created_at']),
            companyId: share['company_id'],
            stake: share['stake'],
            purchasePrice: share['purchased_price'],
            value: companyShareData['value']?.toDouble() ?? 0.0,
            salePrice: share['sale_price'] ?? 0.0,
            purchasable: share['purchasable'],
            userId: share['user_id'],
            company: company,
            isPublic: companyShareData['is_public'] ?? false,
            numberOfShares: companyShareData['number_of_shares'] ?? 0,
            companyShareId: companyShareData['id'],
          );
        }).toList(),
      );
      return shares;
    } catch (e) {
      developer.log('Error fetching for sale shares by company ID: $e');
      return [];
    }
  }

  Future<Map<Player, double>> getInvestorsForCompany(int companyId) async {
    try {
      final response = await _client
          .from('shares')
          .select('user_id, stake')
          .eq('company_id', companyId);

      if (response.isEmpty) {
        developer.log('No investors found for company ID: $companyId');
        return {};
      }

      final Map<int, double> investors = {};
      for (var share in response) {
        final userId = share['user_id'];
        final stake = share['stake']?.toDouble() ?? 0.0;
        if (investors.containsKey(userId)) {
          investors[userId] = investors[userId]! + stake; // Sum stakes
        } else {
          investors[userId] = stake; // Initialize stake
        }
      }

      // Convert user IDs to Player objects
      final Map<Player, double> playerInvestors = {};
      for (var entry in investors.entries) {
        final stake = entry.value;

        // Fetch player details
        final player = await SupabaseHelper.player.getUserByRowId(entry.key);
        playerInvestors[player] = stake; // Map Player to stake
      }
      return playerInvestors;
    } catch (e) {
      developer.log('Error fetching investors for company: $e');
      return {};
    }
  }

  Future<Share> getShareById(int shareId) async {
    try {
      final response =
          await _client
              .from('shares')
              .select(
                "*, company_share:share_id (id, value, is_public, number_of_shares), companies:company_id (id, name, avatar_url, reputation, evaluation, is_public, user_id, created_at, verified, visibility_factor, tax_rate, tax_income_daily, population)",
              )
              .eq('id', shareId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        throw Exception('Share not found for ID: $shareId');
      }

      final companyShareData = response['company_share'];
      final companyData = response['companies'];

      return Share(
        id: response['id'],
        createdAt: DateTime.parse(response['created_at']),
        companyId: response['company_id'],
        stake: response['stake'],
        purchasePrice: response['purchased_price'],
        value: companyShareData['value']?.toDouble() ?? 0.0,
        salePrice: response['sale_price'] ?? 0.0,
        purchasable: response['purchasable'],
        userId: response['user_id'],
        isPublic: companyShareData['is_public'] ?? false,
        numberOfShares: companyShareData['number_of_shares'] ?? 0,
        company: companyData != null ? Company.fromMap(companyData) : null,
        companyShareId: companyShareData['id'],
      );
    } catch (e) {
      developer.log('Error fetching share by ID: $e');
      throw Exception('Failed to fetch share: $e');
    }
  }

  Future<bool> purchaseShares(List<Share> shares) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      for (var share in shares) {
        await _client.rpc(
          'purchase_share',
          params: {'buyer_id': userRowId, 'input_share_id': share.id},
        );
        developer.log('Share purchased successfully: ${share.id}');
      }
      return true;
    } catch (e) {
      developer.log('Error purchasing shares: $e');
      return false;
    }
  }

  Future<List<Share>> getSharesByCompanyId(int companyId) async {
    try {
      final response = await _client
          .from('shares')
          .select(
            "*, company_share:share_id (id, value, is_public, number_of_shares)",
          )
          .eq('company_id', companyId)
          .order('value', ascending: false, referencedTable: 'company_share');
      if (response.isEmpty) {
        return [];
      }

      final List<Share> shares = await Future.wait(
        response.map<Future<Share>>((share) async {
          final companyShareData = share['company_share'];
          return Share(
            id: share['id'],
            createdAt: DateTime.parse(share['created_at']),
            companyId: share['company_id'],
            stake: share['stake'],
            purchasePrice: share['purchased_price'],
            value: companyShareData['value']?.toDouble() ?? 0.0,
            salePrice: share['sale_price'] ?? 0.0,
            purchasable: share['purchasable'],
            userId: share['user_id'],
            isPublic: companyShareData['is_public'] ?? false,
            numberOfShares: companyShareData['number_of_shares'] ?? 0,
            companyShareId: companyShareData['id'],
          );
        }).toList(),
      );
      return shares;
    } catch (e) {
      developer.log('Error fetching shares by company ID: $e');
      return [];
    }
  }

  // ── Moved from other modules ──────────────────────────────────────────────

  Future<CompanyInfo?> getCompanyInfo(Company company) async {
    final userRowId = await SupabaseHelper.player.getPlayerId();
    late final List<Map<String, dynamic>>? orderResponse;
    late final List<Map<String, dynamic>>? companyHistoryResponse;
    late final Map<String, dynamic>? companyShareResponse;

    try {
      await Future.wait([
        _client
            .from('orders')
            .select("*")
            .eq("company_id", company.id)
            .then((value) => orderResponse = value),
        _client
            .from('company_history')
            .select("*")
            .eq("company_id", company.id)
            .order("created_at", ascending: false)
            .then((value) => companyHistoryResponse = value),
        _client
            .from('company_share')
            .select("*")
            .eq("company_id", company.id)
            .limit(1)
            .single()
            .then((value) => companyShareResponse = value),
      ]);

      late final List<Map<String, dynamic>> userOwnedShares;
      late final List<Map<String, dynamic>> existingShares;
      late final List<Map<String, dynamic>> shareHistory;
      late final Share share;
      late final double cheapestShare;

      await Future.wait([
        _client
            .from('shares')
            .select("*")
            .eq("share_id", companyShareResponse!["id"])
            .then((value) => existingShares = value),
        _client
            .from('share_history')
            .select("*")
            .eq("share_id", companyShareResponse!["id"])
            .gt("created_at", DateTime.now().subtract(Duration(days: 120)))
            .then((value) => shareHistory = value),
        SupabaseHelper.share
            .findCheapestShareForCompanyShareId(companyShareResponse!["id"])
            .then((value) => cheapestShare = value),
      ]);

      final shareSingular = existingShares.first;

      share = Share(
        id: shareSingular["id"],
        createdAt: DateTime.parse(shareSingular["created_at"]),
        companyId: shareSingular["company_id"],
        stake: shareSingular["stake"],
        purchasePrice: shareSingular["purchased_price"],
        value: companyShareResponse!["value"],
        salePrice: shareSingular["sale_price"],
        purchasable: shareSingular["purchasable"],
        userId: shareSingular["user_id"],
        isPublic: companyShareResponse!["is_public"],
        numberOfShares: companyShareResponse!["number_of_shares"],
        companyShareId: shareSingular["share_id"],
      );

      userOwnedShares =
          existingShares
              .where((share) => share["user_id"] == userRowId)
              .toList();

      final dailyOrderTotals = <String, double>{};

      for (final row in orderResponse!) {
        final createdAt = DateTime.parse(row['created_at']);
        final day = DateTime(
          createdAt.year,
          createdAt.month,
          createdAt.day,
        ).toIso8601String().substring(0, 10);

        final payment = (row['payment'] as num).toDouble();

        dailyOrderTotals.update(
          day,
          (value) => value + payment,
          ifAbsent: () => payment,
        );
      }

      final now = DateTime.now();
      final thisMonth = now.month;
      final lastMonth = now.month - 1;
      final thisYear = now.year;

      final Map<String, double> thisMonthFiltered = Map.fromEntries(
        dailyOrderTotals.entries.where((entry) {
          final date = DateTime.parse(entry.key);
          return date.month == thisMonth && date.year == thisYear;
        }),
      );

      final Map<String, double> lastMonthFiltered = Map.fromEntries(
        dailyOrderTotals.entries.where((entry) {
          final date = DateTime.parse(entry.key);
          return date.month == lastMonth && date.year == thisYear;
        }),
      );

      final double thisMonthTotalSales = thisMonthFiltered.values.toList().fold(
        0,
        (a, b) => a + b,
      );
      final double lastMonthTotalSales = lastMonthFiltered.values.toList().fold(
        0,
        (a, b) => a + b,
      );
      final double total120DaySales = dailyOrderTotals.values.toList().fold(
        0,
        (a, b) => a + b,
      );

      List<PriceVsTime> reputation = [];
      List<PriceVsTime> sales = [];
      List<PriceVsTime> stockPrice = [];
      List<PriceVsTime> companyEvaluation = [];
      List<Share> shares = [];

      for (final day in dailyOrderTotals.entries) {
        sales.add(PriceVsTime(time: DateTime.parse(day.key), price: day.value));
      }

      for (final entry in companyHistoryResponse!) {
        reputation.add(
          PriceVsTime(
            time: DateTime.parse(entry["created_at"]),
            price: entry["reputation"],
          ),
        );
        companyEvaluation.add(
          PriceVsTime(
            time: DateTime.parse(entry["created_at"]),
            price: entry["evaluation"],
          ),
        );
      }

      for (final entry in shareHistory) {
        stockPrice.add(
          PriceVsTime(
            time: DateTime.parse(entry["created_at"]),
            price: entry['value'],
          ),
        );
      }

      for (final entry in userOwnedShares) {
        shares.add(
          Share(
            companyId: company.id,
            userId: entry['user_id'],
            stake: entry['stake']?.toDouble() ?? 0.0,
            id: entry['id'],
            createdAt: DateTime.parse(entry['created_at']),
            purchasePrice: entry['purchased_price'],
            value: companyShareResponse!["value"],
            salePrice: entry['sale_price'],
            purchasable: entry['purchasable'],
            isPublic: companyShareResponse!["is_public"],
            numberOfShares: companyShareResponse!["number_of_shares"],
            company: company,
            companyShareId: companyShareResponse!["id"],
          ),
        );
      }

      final ownerName = await SupabaseHelper.player.getPlayerNameByUserRowID(
        company.userId,
      );

      reputation.sort((a, b) => a.time.compareTo(b.time));
      sales.sort((a, b) => a.time.compareTo(b.time));
      companyEvaluation.sort((a, b) => a.time.compareTo(b.time));
      stockPrice.sort((a, b) => a.time.compareTo(b.time));

      return CompanyInfo(
        company: company,
        share: share,
        reputation: reputation,
        sales: sales,
        stockPrice: stockPrice,
        companyEvaluation: companyEvaluation,
        usersShares: shares,
        thisMonthTotalSales: thisMonthTotalSales,
        lastMonthTotalSales: lastMonthTotalSales,
        total120DaySales: total120DaySales,
        cheapestShare: cheapestShare,
        ownerName: ownerName,
      );
    } catch (e) {
      developer.log("Error getting company info $e");
      return null;
    }
  }

  Future<List<PriceVsTime>> getSnP500PriceHistory() async {
    try {
      final response = await _client
          .from('company_history')
          .select('id, created_at, evaluation');

      if (response.isEmpty) {
        developer.log('No S&P 500 price history found');
        return [];
      }

      // Daily Value of the Exchange

      final Map<String, double> dailyPrices = {};
      for (var entry in response) {
        final String date = entry['created_at'].split('T')[0];
        final double value = entry['evaluation']?.toDouble() ?? 0.0;

        if (dailyPrices.containsKey(date)) {
          dailyPrices[date] =
              (dailyPrices[date]! + value); // Average the values
        } else {
          dailyPrices[date] = value;
        }
      }

      final List<PriceVsTime> priceHistory =
          dailyPrices.entries.map((entry) {
            final String rounded = entry.value.toStringAsFixed(2);

            return PriceVsTime(
              time: DateTime.parse('${entry.key}T00:00:00Z'),
              price: double.parse(rounded),
            );
          }).toList();

      priceHistory.sort((a, b) => a.time.compareTo(b.time)); // Sort by time

      // return last 30 days of data
      developer.log('S&P 500 price history fetched successfully');
      if (priceHistory.length > 30) {
        return priceHistory.sublist(priceHistory.length - 30);
      }
      return priceHistory;
    } catch (e) {
      developer.log('Error fetching S&P 500 price history: $e');
      return [];
    }
  }

  Future<Share> getOneShareByCompanyShareId(companyShareId) async {
    try {
      final response = await _client
          .from('shares')
          .select(
            "*, company_share:share_id (id, value, is_public, number_of_shares), companies:company_id (id, name, avatar_url, reputation, evaluation, is_public, user_id, created_at, verified, visibility_factor, tax_rate, tax_income_daily, population)",
          )
          .eq('share_id', companyShareId)
          .limit(1);
      final responseData = response[0];

      final companyShareData = responseData['company_share'];
      final companyData = responseData['companies'];
      return Share(
        id: responseData['id'],
        createdAt: DateTime.parse(responseData['created_at']),
        companyId: responseData['company_id'],
        stake: responseData['stake'],
        purchasePrice: responseData['purchased_price'],
        value: companyShareData['value']?.toDouble() ?? 0.0,
        salePrice: responseData['sale_price'] ?? 0.0,
        purchasable: responseData['purchasable'],
        userId: responseData['user_id'],
        isPublic: companyShareData['is_public'] ?? false,
        numberOfShares: companyShareData['number_of_shares'] ?? 0,
        company: companyData != null ? Company.fromMap(companyData) : null,
        companyShareId: companyShareData['id'],
      );
    } catch (e) {
      developer.log('Error fetching share by company share ID: $e');
      throw Exception('Failed to fetch share: $e');
    }
  }

  Future<List<ShareChanges>> getShareChanges() async {
    try {
      final companyShares = await _client
          .from('company_share')
          .select('id, value, is_public, number_of_shares')
          .eq('is_public', true)
          .order('value', ascending: false);
      if (companyShares.isEmpty) {
        developer.log('No public company shares found');
        return [];
      }

      final List<ShareChanges> shareChanges = [];
      for (var companyShare in companyShares) {
        final response = await _client
            .from('share_history')
            .select()
            .eq('share_id', companyShare['id'])
            .order('created_at', ascending: false)
            .limit(5);
        if (response.isEmpty) {
          developer.log(
            'No share history found for share ID: ${companyShare['id']}',
          );
          continue;
        }

        final Share share = await getOneShareByCompanyShareId(
          companyShare['id'],
        );
        if (share.company == null) {
          developer.log(
            'Error: Company not found for share ID: ${companyShare['id']}',
          );
          continue;
        }
        // Extract the latest and previous prices from the response
        if (response.length < 2) {
          developer.log(
            'Error: Not enough data to calculate changes for share ID: ${companyShare['id']}',
          );
          continue;
        }
        // Assuming the response is sorted by created_at in descending order
        // and contains at least two entries for latest and previous prices
        final double? latestPrice = response.first['value']?.toDouble();
        final double? previousPrice =
            response.length > 1 ? response.last['value']?.toDouble() : null;
        if (latestPrice != null) {
          final double change =
              previousPrice != null
                  ? ((latestPrice - previousPrice) / previousPrice) * 100
                  : 0.0; // Calculate percentage change
          shareChanges.add(
            ShareChanges(
              share: share,
              latestValue: latestPrice,
              previousValue: previousPrice ?? 0.0,
              change: change,
            ),
          );
        } else {
          developer.log(
            'Error: Latest price is null for share ID: ${companyShare['id']}',
          );
        }
      }
      developer.log('Share changes fetched successfully');
      return shareChanges;
    } catch (e) {
      developer.log('Error fetching share changes: $e');
      return [];
    }
  }

  Future<double> getUsersAssetEvaluation() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return 0.0;
    }
    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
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

  Future<Map<String, double>> getUsersNetworthBreakdown(int userRowId) async {
    try {
      final shareEvaluations = await _client
          .from('shares')
          .select(
            '*, company_share:share_id (value), companies:company_id (name)',
          )
          .eq('user_id', userRowId);

      final Map<String, double> networthBreakdown = {};

      for (var evaluation in shareEvaluations) {
        final shareValue = evaluation['company_share']['value'] ?? 0.0;
        final companyName = evaluation['companies']['name'] ?? "Unknown";

        networthBreakdown.update(
          companyName,
          (existingValue) => existingValue + shareValue,
          ifAbsent: () => shareValue,
        );
      }

      final currentBalance = await SupabaseHelper.player
          .getUserBalanceForUserRowId(userRowId);

      networthBreakdown.update(
        'Cash',
        (existingValue) => existingValue + currentBalance,
        ifAbsent: () => currentBalance,
      );

      return networthBreakdown;
    } catch (e) {
      developer.log('Error fetching player asset evaluation: $e');
      return {};
    }
  }
}
