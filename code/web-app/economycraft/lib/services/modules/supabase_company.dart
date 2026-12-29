import 'dart:math';

import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/services/modules/supabase_player.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/share.dart';
import 'package:economycraft/classes/company_info.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:fraction/fraction.dart';
import 'package:intl/intl.dart';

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

  Future<List<ColonyCitizen>?> getColonyCitizens(int colonyId) async {
    try {
      final response = await _client
          .from('users')
          .select(
            '${SupabasePlayer.playerSelect}, '
            'loans!user_id(*), '
            'products!user_id(*, valid_market_items:market_item_id(*), '
            'users:user_id(${SupabasePlayer.playerSelect}))',
          )
          .eq('linked_colony', colonyId);

      return response.map((user) {
        final loans =
            (user['loans'] as List? ?? [])
                .map((loan) => Loan.fromMap(loan as Map<String, dynamic>))
                .toList();
        final products =
            (user['products'] as List? ?? [])
                .map(
                  (product) => Product.fromMap(product as Map<String, dynamic>),
                )
                .toList();

        return ColonyCitizen(
          player: Player.fromMap(user),
          loans: loans,
          products: products,
        );
      }).toList();
    } catch (e) {
      developer.log('Error fetching citizens for colony: $e');
      return null;
    }
  }

  // ── Reputation history ─────────────────────────────────────────────────────

  /// The colony's reputation events, newest first, or null if they could
  /// not be loaded. With [since], only events from that time on.
  Future<List<ReputationEvent>?> getColonyReputationHistory(
    int companyId, {
    DateTime? since,
  }) async {
    try {
      var query = _client
          .from('reputation_history')
          .select()
          .eq('company_id', companyId);
      if (since != null) {
        query = query.gte('created_at', since.toUtc().toIso8601String());
      }
      final response = await query.order('created_at', ascending: false);
      return response.map(ReputationEvent.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching colony reputation history: $e');
      return null;
    }
  }

  /// Reputation events in the colony caused by one citizen, newest first,
  /// or null if they could not be loaded.
  Future<List<ReputationEvent>?> getCitizenReputationEvents(
    int companyId,
    int userId,
  ) async {
    try {
      final response = await _client
          .from('reputation_history')
          .select()
          .eq('company_id', companyId)
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      return response.map(ReputationEvent.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching citizen reputation events: $e');
      return null;
    }
  }

  // ── AI citizens ────────────────────────────────────────────────────────────

  static const _uniqueViolationCode = '23505';
  static const _maxDefaultNameAttempts = 5;
  static final _random = Random();

  /// The jobs an AI citizen can be given, sorted by name.
  Future<List<AiType>> getAiTypes() async {
    try {
      final response = await _client
          .from('ai_type')
          .select()
          .order('ai_type_name', ascending: true);
      return response.map(AiType.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching AI types: $e');
      return [];
    }
  }

  /// Whether no user, real or AI, already has [name] as their username.
  /// Returns false if the check fails.
  Future<bool> isCitizenNameAvailable(String name) async {
    try {
      final response =
          await _client
              .from('users')
              .select('id')
              .eq('minecraft_username', name)
              .limit(1)
              .maybeSingle();
      return response == null;
    } catch (e) {
      developer.log('Error checking citizen name: $e');
      return false;
    }
  }

  /// Adds an AI citizen with [job] to the colony and returns it, or null if
  /// it could not be created.
  ///
  /// With no [name], a default like "Farmer 4821" is used, retrying with a
  /// new number if it is taken. Default names contain a space, which a real
  /// Minecraft username can't, so they never block a real player's username.
  ///
  /// Does not update the colony's population: call [updateColonyPopulation]
  /// afterwards.
  Future<Player?> addAiCitizen({
    required int colonyId,
    required AiType job,
    String? name,
  }) async {
    if (name != null) {
      return _insertAiCitizen(colonyId: colonyId, job: job, name: name);
    }

    for (var attempt = 0; attempt < _maxDefaultNameAttempts; attempt++) {
      final defaultName = '${job.name} ${1000 + _random.nextInt(9000)}';
      try {
        return await _insertAiCitizen(
          colonyId: colonyId,
          job: job,
          name: defaultName,
          rethrowNameTaken: true,
        );
      } on PostgrestException {
        developer.log('Default citizen name $defaultName taken, retrying');
      }
    }
    developer.log('Could not find a free default name for a citizen');
    return null;
  }

  /// Inserts the AI user row. `user_id` is set to null explicitly because
  /// its default is the signed-in owner's auth id, which is unique.
  ///
  /// With [rethrowNameTaken], a unique-name violation is rethrown so the
  /// caller can retry with another name.
  Future<Player?> _insertAiCitizen({
    required int colonyId,
    required AiType job,
    required String name,
    bool rethrowNameTaken = false,
  }) async {
    try {
      final response =
          await _client
              .from('users')
              .insert({
                'user_id': null,
                'minecraft_username': name,
                'money': 0,
                'ai': true,
                'ai_type': job.id,
                'linked_colony': colonyId,
              })
              .select(SupabasePlayer.playerSelect)
              .single();
      return Player.fromMap(response);
    } on PostgrestException catch (e) {
      if (rethrowNameTaken && e.code == _uniqueViolationCode) rethrow;
      developer.log('Error adding AI citizen: $e');
      return null;
    } catch (e) {
      developer.log('Error adding AI citizen: $e');
      return null;
    }
  }

  /// Sets the colony's population to its number of AI citizens and returns
  /// it, or null if it could not be updated. Recounting rather than adding
  /// one means a failed update corrects itself the next time this runs.
  Future<int?> updateColonyPopulation(int colonyId) async {
    try {
      final citizens = await _client
          .from('users')
          .select('id')
          .eq('linked_colony', colonyId)
          .eq('ai', true);
      final population = citizens.length;

      await _client
          .from('companies')
          .update({'population': population})
          .eq('id', colonyId);
      return population;
    } catch (e) {
      developer.log('Error updating colony population: $e');
      return null;
    }
  }

  Future<List<ReputationEvent>?> getColonyReputationEvents(int colonyId) async {
    try {
      final response = await _client
          .from("reputation_history")
          .select()
          .eq("company_id", colonyId)
          .order("created_at", ascending: false);

      return response.map((event) => ReputationEvent.fromMap(event)).toList();
    } catch (e) {
      developer.log('error getting colony reputation events: $e');
      return null;
    }
  }

  /// The colony's campaigns that haven't ended yet (running or scheduled),
  /// soonest-ending first.
  Future<List<AdCampaign>?> fetchAdCampaignsForColonyId(int colonyId) async {
    try {
      final response = await _client
          .from("ad_campaigns")
          .select()
          .eq("company_id", colonyId)
          .gt("ends_at", DateTime.now().toUtc().toIso8601String())
          .order("ends_at", ascending: true);

      return response.map((event) => AdCampaign.fromMap(event)).toList();
    } catch (e) {
      developer.log('error getting ad campaign events: $e');
      return null;
    }
  }

  /// Campaigns that have started and ran at any time after [since], ended
  /// ones included, oldest first. Null if they could not be loaded.
  Future<List<AdCampaign>?> fetchAdCampaignsInRange(
    int colonyId, {
    DateTime? since,
  }) async {
    try {
      var query = _client
          .from('ad_campaigns')
          .select()
          .eq('company_id', colonyId)
          .lt('started_at', DateTime.now().toUtc().toIso8601String());
      if (since != null) {
        query = query.gt('ends_at', since.toUtc().toIso8601String());
      }
      final response = await query.order('started_at', ascending: true);
      return response.map(AdCampaign.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching ad campaigns in range: $e');
      return null;
    }
  }

  Future<bool> insertAdCampaignForColonyId({
    required int colonyId,
    required AdCampaignTier tier,
    required DateTime startTime,
    required DateTime endTime,
    required double cost,
    required int populationAtPurchase,
  }) async {
    try {
      final response =
          await _client
              .from("ad_campaigns")
              .insert({
                "company_id": colonyId,
                "tier": tier.dbValue,
                // DateTime isn't JSON-encodable; send UTC ISO strings so the
                // owner's local midnight is stored as the right instant.
                "started_at": startTime.toUtc().toIso8601String(),
                "ends_at": endTime.toUtc().toIso8601String(),
                "cost": cost,
                "population_at_purchase": populationAtPurchase,
              })
              .select()
              .maybeSingle();

      if (response != null) {
        return true;
      }

      return false;
    } catch (e) {
      developer.log('Unable to insert ad campaign for colony id $e');
      return false;
    }
  }

  /// Adds a row to `colony_policy_events`, the colony's policy history.
  ///
  /// [oldValue] and [newValue] are stored as text (numbers are converted);
  /// leave [oldValue] out when something is created and [newValue] out when
  /// something is removed. Tariff events need [targetColonyId].
  Future<bool> logPolicyEvent({
    required int colonyId,
    required PolicyEventType eventType,
    Object? oldValue,
    Object? newValue,
    int? targetColonyId,
  }) async {
    try {
      final response =
          await _client
              .from("colony_policy_events")
              .insert(
                ColonyPolicyEvent.toInsertMap(
                  companyId: colonyId,
                  eventType: eventType,
                  oldValue: oldValue,
                  newValue: newValue,
                  targetCompanyId: targetColonyId,
                ),
              )
              .select()
              .maybeSingle();

      if (response != null) {
        return true;
      }

      return false;
    } catch (e) {
      developer.log('Unable to log policy event ${eventType.dbValue}: $e');
      return false;
    }
  }

  /// One page of the colony's policy history, newest first, or null if it
  /// could not be loaded. With [types], only events of those types.
  Future<List<ColonyPolicyEvent>?> fetchPolicyEvents({
    required int colonyId,
    required int offset,
    required int limit,
    List<PolicyEventType>? types,
  }) async {
    try {
      var query = _client
          .from('colony_policy_events')
          .select('*, target_colony:target_company_id(name)')
          .eq('company_id', colonyId);
      if (types != null) {
        query = query.inFilter('event_type', [
          for (final type in types) type.dbValue,
        ]);
      }
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return response.map(ColonyPolicyEvent.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching policy events: $e');
      return null;
    }
  }

  /// Every policy change since [since], oldest first, or null if they could
  /// not be loaded. Unlike [fetchPolicyEvents], this isn't paged.
  Future<List<ColonyPolicyEvent>?> fetchPolicyEventsInRange(
    int colonyId, {
    DateTime? since,
  }) async {
    try {
      var query = _client
          .from('colony_policy_events')
          .select('*, target_colony:target_company_id(name)')
          .eq('company_id', colonyId);
      if (since != null) {
        query = query.gte('created_at', since.toUtc().toIso8601String());
      }
      // Newest first, so Supabase's row limit can only drop the oldest.
      final response = await query.order('created_at', ascending: false);
      return response.reversed.map(ColonyPolicyEvent.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching policy events in range: $e');
      return null;
    }
  }

  // ── Economy ────────────────────────────────────────────────────────────────

  /// The colony's daily figures since [since], oldest first, or null if they
  /// could not be loaded.
  Future<List<ColonyHistoryEntry>?> getColonyHistory(
    int colonyId, {
    DateTime? since,
  }) async {
    try {
      var query = _client
          .from('company_history')
          .select(
            'created_at, evaluation, tax_revenue, owner_debt, citizen_debt',
          )
          .eq('company_id', colonyId);
      if (since != null) {
        query = query.gte('created_at', since.toUtc().toIso8601String());
      }
      // Newest first, so Supabase's row limit can only drop the oldest.
      final response = await query.order('created_at', ascending: false);
      return response.reversed.map(ColonyHistoryEntry.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching colony history: $e');
      return null;
    }
  }

  /// What the colony traded per day, item and partner, oldest first, or null
  /// if it could not be loaded. Only the colony's owner may load it.
  ///
  /// [sinceDay] is the first calendar day to include, not a moment in time,
  /// so it is sent exactly as given without converting it to UTC.
  Future<List<ColonyTradeEntry>?> getColonyTrade(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    try {
      final response = await _getColonyTradeRpc(
        colonyId: colonyId,
        sinceDay: sinceDay,
      );
      return response.map(ColonyTradeEntry.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching colony trade: $e');
      return null;
    }
  }

  // ── Policy: tax and tariffs ────────────────────────────────────────────────

  /// Every colony, verified or not and AI colonies included, sorted by name.
  /// Unlike [getCompanies], which only returns verified colonies.
  Future<List<Company>?> getAllColonies() async {
    try {
      final response = await _client
          .from('companies')
          .select()
          .order('name', ascending: true);
      return response.map(Company.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching all colonies: $e');
      return null;
    }
  }

  /// Sets the colony's tax rate, a fraction from 0 to 1. Returns true when
  /// the row was updated.
  Future<bool> updateColonyTaxRate(int colonyId, double rate) async {
    try {
      final response =
          await _client
              .from('companies')
              .update({'tax_rate': rate})
              .eq('id', colonyId)
              .select('id')
              .maybeSingle();
      return response != null;
    } catch (e) {
      developer.log('Error updating colony tax rate: $e');
      return false;
    }
  }

  /// Tariffs [colonyId] places on other colonies, most recently changed
  /// first, each joined with its target colony. Null if they could not be
  /// loaded.
  Future<List<Tariff>?> fetchTariffsSetByColony(int colonyId) async {
    try {
      final response = await _client
          .from('tariffs')
          .select('*, colony:target_company_id(id, name, avatar_url)')
          .eq('company_id', colonyId)
          .order('updated_at', ascending: false);
      return response.map(Tariff.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching tariffs set by colony: $e');
      return null;
    }
  }

  /// Tariffs other colonies place on [colonyId], highest rate first, each
  /// joined with the colony that set it. Null if they could not be loaded.
  Future<List<Tariff>?> fetchTariffsOnColony(int colonyId) async {
    try {
      final response = await _client
          .from('tariffs')
          .select('*, colony:company_id(id, name, avatar_url)')
          .eq('target_company_id', colonyId)
          .order('rate', ascending: false);
      return response.map(Tariff.fromMap).toList();
    } catch (e) {
      developer.log('Error fetching tariffs on colony: $e');
      return null;
    }
  }

  /// Places [colonyId]'s tariff on [targetColonyId] at [rate] (a fraction,
  /// [Tariff.minRate]–[Tariff.maxRate]), or changes it if one already
  /// exists. Relies on the `tariffs_pair_unique` constraint. Returns true
  /// when the row was saved.
  Future<bool> upsertTariff({
    required int colonyId,
    required int targetColonyId,
    required double rate,
  }) async {
    try {
      final response =
          await _client
              .from('tariffs')
              .upsert({
                'company_id': colonyId,
                'target_company_id': targetColonyId,
                'rate': rate,
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              }, onConflict: 'company_id,target_company_id')
              .select('id')
              .maybeSingle();
      return response != null;
    } catch (e) {
      developer.log('Error saving tariff: $e');
      return false;
    }
  }

  /// Deletes the tariff row [tariffId]. Returns true when a row was deleted.
  Future<bool> deleteTariff(int tariffId) async {
    try {
      final response =
          await _client
              .from('tariffs')
              .delete()
              .eq('id', tariffId)
              .select('id')
              .maybeSingle();
      return response != null;
    } catch (e) {
      developer.log('Error deleting tariff: $e');
      return false;
    }
  }

  // ── Database functions (RPC) ───────────────────────────────────────────────

  /// Calls `get_colony_trade`. Returns one row per day, item and partner.
  Future<List<Map<String, dynamic>>> _getColonyTradeRpc({
    required int colonyId,
    DateTime? sinceDay,
  }) async {
    final response = await _client.rpc<List<dynamic>>(
      'get_colony_trade',
      params: {
        'p_company_id': colonyId,
        'p_since':
            sinceDay == null ? null : DateFormat('yyyy-MM-dd').format(sinceDay),
      },
    );
    return response.cast<Map<String, dynamic>>();
  }
}
