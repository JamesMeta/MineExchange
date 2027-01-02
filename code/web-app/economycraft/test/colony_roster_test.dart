import 'package:economycraft/classes/colony_roster.dart';
import 'package:economycraft/classes/colony_roster_sort.dart';
import 'package:economycraft/classes/combined_gdp.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/player_overview/widgets/colony_roster_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Company _colony(int id, String name, {required int ownerId, double gdp = 0}) =>
    Company.fromMap({
      'id': id,
      'name': name,
      'user_id': ownerId,
      'evaluation': gdp,
    });

Player _player(
  int id,
  String name, {
  int? colonyId,
  double money = 0,
  bool ai = false,
}) => Player.fromMap({
  'id': id,
  'minecraft_username': name,
  'linked_colony': colonyId,
  'money': money,
  'ai': ai,
});

ColonyHistoryEntry _history(DateTime recordedAt, double gdp) =>
    ColonyHistoryEntry(recordedAt: recordedAt, gdp: gdp, taxRevenue: 0);

List<ColonyRoster> _rosters() => ColonyRoster.group(
  colonies: [
    _colony(1, 'Ashford', ownerId: 10, gdp: 500),
    _colony(2, 'Brookside', ownerId: 20, gdp: 9000),
  ],
  players: [
    _player(11, 'Rich', colonyId: 1, money: 800),
    _player(10, 'Alex', colonyId: 1, money: 100),
    _player(12, 'Poor', colonyId: 1, money: 5),
    _player(20, 'Bea', colonyId: 2, money: 50),
    _player(30, 'Drifter'),
  ],
);

void main() {
  test('groups players by colony', () {
    final rosters = _rosters();

    expect(rosters.map((r) => r.colony?.name), ['Ashford', 'Brookside', null]);
    expect(rosters.first.owner?.name, 'Alex');
    expect(rosters.last.players.single.name, 'Drifter');
  });

  test('orders players by cash minus debt, with the owner first', () {
    final ashford = _rosters().first;

    expect(
      ashford.playersByNetWorth({10: 0, 11: 1234, 12: 0}).map((p) => p.name),
      ['Alex', 'Poor', 'Rich'],
    );
    expect(ashford.playersByNetWorth(null).map((p) => p.name), [
      'Alex',
      'Rich',
      'Poor',
    ]);
  });

  test('every sort keeps players without a colony last', () {
    for (final sort in ColonyRosterSort.values) {
      expect(sort.apply(_rosters()).last.colony, isNull);
    }
    expect(
      ColonyRosterSort.highestGdp.apply(_rosters()).first.colony?.name,
      'Brookside',
    );
  });

  test('counts players and AI citizens separately', () {
    final rosters = ColonyRoster.group(
      colonies: [
        _colony(1, 'Bots', ownerId: 10),
        _colony(2, 'People', ownerId: 20),
      ],
      players: [
        _player(10, 'Alex', colonyId: 1),
        _player(11, 'Farmer 1', colonyId: 1, ai: true),
        _player(12, 'Farmer 2', colonyId: 1, ai: true),
        _player(20, 'Bea', colonyId: 2),
        _player(21, 'Cal', colonyId: 2),
      ],
    );

    expect(rosters.first.playerCount, 1);
    expect(rosters.first.aiCitizenCount, 2);
    expect(
      ColonyRosterSort.mostPlayers.apply(rosters).first.colony?.name,
      'People',
    );
  });

  testWidgets('labels AI citizens and reloads debts after a refresh', (
    tester,
  ) async {
    var drifterDebt = 300.0;
    var loads = 0;
    Widget buildList(List<ColonyRoster> rosters) => MaterialApp(
      home: Scaffold(
        body: ColonyRosterList(
          rosters: rosters,
          combinedGdpFuture: Future.value(const []),
          loadDebts: (_) async {
            loads++;
            return {30: drifterDebt};
          },
          loadNetworthHistory: (_) async => [],
        ),
      ),
    );
    List<ColonyRoster> loadRosters() => ColonyRoster.group(
      colonies: [_colony(1, 'Ashford', ownerId: 10)],
      players: [
        _player(10, 'Alex', colonyId: 1),
        _player(11, 'Farmer 1', colonyId: 1, ai: true),
        _player(30, 'Drifter', money: 1000),
      ],
    );

    await tester.pumpWidget(buildList(loadRosters()));
    await tester.pumpAndSettle();
    expect(find.text('1 player · 1 AI citizen'), findsOneWidget);
    expect(find.text('Players: 2'), findsOneWidget);
    expect(find.text('AI citizens: 1'), findsOneWidget);

    await tester.ensureVisible(find.text('No colony'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No colony'));
    await tester.pumpAndSettle();
    expect(find.text(r'$300'), findsOneWidget);
    expect(find.text(r'$700'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'drift');
    await tester.pumpAndSettle();
    expect(loads, 1);

    drifterDebt = 100;
    await tester.pumpWidget(buildList(loadRosters()));
    await tester.pumpAndSettle();
    expect(loads, 2);
    expect(find.text(r'$900'), findsOneWidget);
  });

  test('search keeps only matching players unless the colony matches', () {
    final ashford = _rosters().first;

    expect(ashford.search('rich')?.players.single.name, 'Rich');
    expect(ashford.search('ashf')?.players, hasLength(3));
    expect(ashford.search('nobody'), isNull);
  });

  test('combines GDP by day across colonies, oldest first', () {
    final combined = combineGdpByDay([
      [
        _history(DateTime.utc(2026, 12, 1, 12), 100),
        _history(DateTime.utc(2026, 12, 2, 12), 150),
      ],
      // Founded a day later.
      [_history(DateTime.utc(2026, 12, 2, 12), 50)],
    ]);

    expect(combined.map((point) => point.price), [100, 200]);
  });

  for (final width in [420.0, 1300.0]) {
    testWidgets('shows owner, GDP, debt and graph at $width wide', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ColonyRosterList(
              rosters: _rosters(),
              combinedGdpFuture: Future.value([
                for (var daysAgo = 5; daysAgo > 0; daysAgo--)
                  PriceVsTime(
                    time: DateTime.now().subtract(Duration(days: daysAgo)),
                    price: 1000.0 * daysAgo,
                  ),
              ]),
              loadDebts:
                  (colony) async =>
                      colony == null ? null : {10: 0, 11: 1234, 12: 0},
              loadNetworthHistory:
                  (_) async => [
                    PriceVsTime(time: DateTime(2026, 12, 1), price: 100),
                    PriceVsTime(time: DateTime(2026, 12, 2), price: 800),
                  ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Combined GDP of all colonies'), findsOneWidget);
      expect(find.byType(TimeSeriesChart), findsOneWidget);
      await tester.tap(find.text('7D'));
      await tester.pumpAndSettle();

      expect(find.text('Owner: Alex'), findsOneWidget);
      expect(find.text(r'$9,000'), findsOneWidget);

      await tester.ensureVisible(find.text('Ashford'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ashford'));
      await tester.pumpAndSettle();
      expect(find.text(r'$1,234'), findsOneWidget);
      expect(find.text(r'-$434'), findsOneWidget);

      await tester.ensureVisible(find.text('Rich'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rich'));
      await tester.pumpAndSettle();
      expect(find.text('Net worth over time'), findsOneWidget);

      await tester.ensureVisible(find.text('No colony'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No colony'));
      await tester.pumpAndSettle();
      expect(find.text('—'), findsNWidgets(2));
    });
  }
}
