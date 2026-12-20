import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/share.dart';
import 'package:economycraft/classes/company_info.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:fraction/fraction.dart';

class SupabaseCompany {
  static final _client = Supabase.instance.client;

  /// Creates a colony owned by the current player and returns its row id,
  /// or null if it could not be created.
  Future<int?> createCompany(String name, String companyAvatarUrl) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final userRowId = await SupabaseHelper.player.getPlayerId();
      final companyRowId = await _client
          .from('companies')
          .insert({
            'name': name,
            'avatar_url': companyAvatarUrl,
            'user_id': userRowId,
          })
          .select('id');
      if (companyRowId.isEmpty) {
        developer.log('Error: Company creation failed');
        return null;
      }
      // await SupabaseHelper.share.newCompanyStockOptions(
      //   userRowId,
      //   companyRowId[0]['id'],
      // );
      return companyRowId[0]['id'] as int;
    } catch (e) {
      developer.log('Error creating company: $e');
      return null;
    }
  }

  Future<bool> checkForCompanyName(String name) async {
    try {
      final response =
          await _client
              .from('companies')
              .select('name')
              .eq('name', name)
              .limit(1)
              .maybeSingle();

      if (response == null) {
        return true;
      }
      return false;
    } catch (e) {
      developer.log('Error checking for company name: $e');
      return false;
    }
  }

  Future<List<Company>> getCompanies() async {
    try {
      final response = await _client
          .from('companies')
          .select()
          .eq('verified', true);
      if (response.isEmpty) {
        return [];
      }
      final List<Company> companies =
          response.map<Company>((company) {
            return Company.fromMap(company);
          }).toList();
      return companies;
    } catch (e) {
      developer.log('Error fetching companies: $e');
      return [];
    }
  }

  Future<Company?> getCompanyById(int companyId) async {
    try {
      final response =
          await _client
              .from('companies')
              .select()
              .eq('id', companyId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return null;
      }
      return Company.fromMap(response);
    } catch (e) {
      developer.log('Error fetching company by ID: $e');
      return null;
    }
  }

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

  Future<int> getCompanyOwnerId(int companyId) async {
    try {
      final response =
          await _client
              .from('companies')
              .select('user_id')
              .eq('id', companyId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return 0;
      }
      return response['user_id'];
    } catch (e) {
      developer.log('Error fetching company owner ID: $e');
      return 0;
    }
  }

  Future<bool> isCompanyOwner(int companyId) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return false;
    }

    try {
      final userTableId = await SupabaseHelper.player.getPlayerId();

      final response =
          await _client
              .from('companies')
              .select('id')
              .eq('user_id', userTableId)
              .eq('id', companyId)
              .limit(1)
              .single();
      return response.isNotEmpty;
    } catch (e) {
      developer.log('Error checking company ownership: $e');
      return false;
    }
  }

  Future<List<Company>> getCompaniesByUser() async {
    final userRowId = await SupabaseHelper.player.getPlayerId();

    try {
      final response = await _client
          .from('companies')
          .select()
          .eq('user_id', userRowId)
          .order('created_at', ascending: false);
      if (response.isEmpty) {
        return [];
      }
      final List<Company> companies =
          response.map<Company>((company) {
            return Company.fromMap(company);
          }).toList();
      return companies;
    } catch (e) {
      developer.log('Error fetching companies by user ID: $e');
      return [];
    }
  }

  Future<void> updateCompanyName(int companyId, String newName) async {
    try {
      await _client
          .from('companies')
          .update({'name': newName})
          .eq('id', companyId);
    } catch (e) {
      developer.log('Error updating company name: $e');
    }
  }

  Future<Company?> getUsersColony() async {
    final userRowId = await SupabaseHelper.player.getPlayerId();

    try {
      final response =
          await _client
              .from('companies')
              .select()
              .eq('user_id', userRowId)
              .limit(1)
              .single();
      if (response.isEmpty) {
        return null;
      }
      return Company.fromMap(response);
    } catch (e) {
      developer.log('Error fetching user\'s colony: $e');
      return null;
    }
  }
}
