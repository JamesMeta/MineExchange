// The colony tabs import package:web, so this only compiles for a browser:
// flutter test --platform chrome test/colony_dashboard_refresh_test.dart
@TestOn('browser')
library;

import 'dart:async';

import 'package:economycraft/classes/colony_overview_loader.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/screens/colony_management/colony_section.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/colony_citizens_section.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_dashboard.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_header_card.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_section_nav.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/colony_economy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_range_bar.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/colony_marketing_section.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/colony_policy_section.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_history_card.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Company _colony({required int reputation, String name = 'Oakvale'}) =>
    Company.fromMap({
      'id': 1,
      'name': name,
      'user_id': 1,
      'reputation': reputation,
    });

/// Has no data except the colony, which each fetch takes from [pending].
class _FakeLoader extends ColonyOverviewLoader {
  final List<Completer<Company?>> pending = [];
  int historyFetches = 0;
  int citizenFetches = 0;
  int policyFetches = 0;

  @override
  Future<Company?> fetchColony() {
    pending.add(Completer());
    return pending.last.future;
  }

  @override
  Future<List<ColonyHistoryEntry>?> fetchHistory(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    historyFetches++;
    return [];
  }

  @override
  Future<List<ColonyTradeEntry>?> fetchTrade(
    int colonyId, {
    DateTime? sinceDay,
  }) async => [];

  @override
  Future<List<AdCampaign>?> fetchCampaigns(
    int colonyId, {
    DateTime? sinceDay,
  }) async => [];

  @override
  Future<List<ColonyPolicyEvent>?> fetchPolicyEvents(
    int colonyId, {
    DateTime? sinceDay,
  }) async {
    policyFetches++;
    return [];
  }

  @override
  Future<List<ReputationEvent>?> fetchReputation(
    int colonyId, {
    DateTime? sinceDay,
  }) async => [];

  @override
  Future<List<ColonyCitizen>?> fetchCitizens(int colonyId) async {
    citizenFetches++;
    return [];
  }

  @override
  Future<List<Loan>?> fetchOwnerLoans() async => [];

  @override
  Future<List<Tariff>?> fetchTariffsSet(int colonyId) async => [];

  @override
  Future<List<Tariff>?> fetchTariffsOnColony(int colonyId) async => [];

  @override
  Future<List<AdCampaign>?> fetchCurrentCampaigns(int colonyId) async => [];

  @override
  Future<List<ColonyPolicyEvent>?> fetchLastTaxChange(int colonyId) async => [];
}

void main() {
  late _FakeLoader loader;

  // Citizens and Policy call Supabase themselves. Nothing listens at this
  // address, so their requests fail and they show their error states.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://127.0.0.1:1',
      anonKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
    );
  });

  /// Finishes animations and the Supabase requests, which run in real time.
  /// One that failed after a test ended would leave a timer pending. Repeats
  /// because some requests wait for another.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> pumpDashboard(
    WidgetTester tester, {
    bool refreshOnOpen = true,
  }) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    loader = _FakeLoader();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColonyDashboard(
            initialColony: _colony(reputation: 100),
            refreshOnOpen: refreshOnOpen,
            loader: loader,
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Company shown(WidgetTester tester) =>
      tester
          .widget<ColonyHeaderCard>(
            find.byType(ColonyHeaderCard, skipOffstage: false),
          )
          .colony;

  Future<void> open(WidgetTester tester, ColonySection section) async {
    tester
        .widget<ColonySectionNav>(find.byType(ColonySectionNav))
        .onSectionSelected(section);
    await settle(tester);
  }

  testWidgets('shows the passed colony, then the current one', (tester) async {
    await pumpDashboard(tester);
    expect(shown(tester).reputation, 100);

    loader.pending.single.complete(_colony(reputation: 140));
    await settle(tester);
    expect(shown(tester).reputation, 140);
  });

  testWidgets('does not refetch a colony that was just loaded', (tester) async {
    await pumpDashboard(tester, refreshOnOpen: false);
    expect(loader.pending, isEmpty);
  });

  testWidgets('keeps the old colony when the refetch fails', (tester) async {
    await pumpDashboard(tester);
    loader.pending.single.complete(null);
    await settle(tester);
    expect(shown(tester).reputation, 100);
  });

  testWidgets('refetches on an Economy refresh and on return to Overview', (
    tester,
  ) async {
    await pumpDashboard(tester, refreshOnOpen: false);
    await open(tester, ColonySection.economy);
    expect(loader.pending, isEmpty);

    final historyBefore = loader.historyFetches;
    tester.widget<EconomyRangeBar>(find.byType(EconomyRangeBar)).onRefresh!();
    loader.pending.single.complete(_colony(reputation: 140));
    await settle(tester);
    expect(
      tester
          .widget<ColonyEconomySection>(find.byType(ColonyEconomySection))
          .colony
          .reputation,
      140,
    );
    // Once for the charts and once for the weekly GDP change.
    expect(loader.historyFetches, historyBefore + 2);

    await open(tester, ColonySection.overview);
    loader.pending.last.complete(_colony(reputation: 150));
    await settle(tester);
    expect(loader.pending, hasLength(2));
    expect(shown(tester).reputation, 150);
  });

  testWidgets('a refetch does not undo an edit made meanwhile', (tester) async {
    await pumpDashboard(tester);
    await open(tester, ColonySection.settings);
    tester
        .widget<ColonySettingsSection>(find.byType(ColonySettingsSection))
        .onNameChanged('Pinewood');
    await tester.pump();

    // Read from the database before the rename was saved.
    loader.pending.first.complete(_colony(reputation: 140));
    await settle(tester);
    expect(shown(tester).name, 'Pinewood');
    expect(loader.pending, hasLength(2));

    loader.pending.last.complete(_colony(reputation: 140, name: 'Pinewood'));
    await settle(tester);
    expect(shown(tester).name, 'Pinewood');
    expect(shown(tester).reputation, 140);
  });

  testWidgets('an edit or refetch that ends after leaving is ignored', (
    tester,
  ) async {
    await pumpDashboard(tester);
    await open(tester, ColonySection.settings);
    final onNameChanged =
        tester
            .widget<ColonySettingsSection>(find.byType(ColonySettingsSection))
            .onNameChanged;
    await tester.pumpWidget(const SizedBox());

    onNameChanged('Pinewood');
    loader.pending.single.complete(_colony(reputation: 140));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  /// Changes each time the Citizens tab loads its citizens.
  Future<Object?>? citizensLoad(WidgetTester tester) =>
      tester
          .widget<FutureBuilder<Object?>>(
            find
                .descendant(
                  of: find.byType(ColonyCitizensSection, skipOffstage: false),
                  matching: find.byWidgetPredicate(
                    (widget) => widget is FutureBuilder,
                    skipOffstage: false,
                  ),
                  skipOffstage: false,
                )
                .first,
          )
          .future;

  int historyRevision(WidgetTester tester) =>
      tester
          .widget<PolicyHistoryCard>(
            find.byType(PolicyHistoryCard, skipOffstage: false),
          )
          .revision;

  for (final (change, section) in [
    ('a bailout', ColonySection.citizens),
    ('a new citizen', ColonySection.settings),
  ]) {
    testWidgets('$change reloads the sections already open', (tester) async {
      await pumpDashboard(tester, refreshOnOpen: false);
      await open(tester, ColonySection.citizens);
      await open(tester, ColonySection.economy);
      await open(tester, ColonySection.policy);
      await open(tester, section);
      final citizensBefore = citizensLoad(tester);
      final economyBefore = loader.citizenFetches;
      final historyBefore = historyRevision(tester);
      expect(loader.pending, isEmpty);

      if (section == ColonySection.citizens) {
        tester
            .widget<ColonyCitizensSection>(find.byType(ColonyCitizensSection))
            .onCitizensChanged();
      } else {
        // Without a new population, as when the recount fails.
        tester
            .widget<ColonySettingsSection>(find.byType(ColonySettingsSection))
            .onCitizenAdded();
      }
      await settle(tester);

      expect(citizensLoad(tester), isNot(same(citizensBefore)));
      expect(loader.citizenFetches, economyBefore + 1);
      expect(historyRevision(tester), historyBefore + 1);
      expect(loader.pending, hasLength(1));
    });
  }

  testWidgets('a citizen change does not load sections never opened', (
    tester,
  ) async {
    await pumpDashboard(tester, refreshOnOpen: false);
    await open(tester, ColonySection.settings);
    // The Overview loads them too, for its alerts.
    final fetchesBefore = loader.citizenFetches;
    tester
        .widget<ColonySettingsSection>(find.byType(ColonySettingsSection))
        .onCitizenAdded();
    await settle(tester);
    expect(loader.citizenFetches, fetchesBefore);
    expect(
      find.byType(ColonyCitizensSection, skipOffstage: false),
      findsNothing,
    );
  });

  for (final (change, section) in [
    ('a tax or tariff change', ColonySection.policy),
    ('a campaign launch', ColonySection.marketing),
  ]) {
    testWidgets('$change reloads the Economy charts and policy history', (
      tester,
    ) async {
      await pumpDashboard(tester, refreshOnOpen: false);
      await open(tester, ColonySection.economy);
      await open(tester, ColonySection.policy);
      await open(tester, section);
      final policyBefore = loader.policyFetches;
      final citizensBefore = loader.citizenFetches;
      final historyBefore = historyRevision(tester);

      if (section == ColonySection.policy) {
        tester
            .widget<ColonyPolicySection>(find.byType(ColonyPolicySection))
            .onPolicyLogged();
      } else {
        tester
            .widget<ColonyMarketingSection>(find.byType(ColonyMarketingSection))
            .onCampaignLaunched();
      }
      await settle(tester);

      expect(loader.policyFetches, policyBefore + 1);
      expect(historyRevision(tester), historyBefore + 1);
      // Neither changes debt, so that isn't refetched.
      expect(loader.citizenFetches, citizensBefore);
    });
  }
}
