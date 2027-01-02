import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/player.dart';

/// A colony with its owner and everyone linked to it.
class ColonyRoster {
  /// Null for the group of players who aren't linked to any colony.
  final Company? colony;

  /// The colony's owner, who may themselves be linked to another colony.
  final Player? owner;

  /// Everyone linked to the colony, AI citizens included.
  final List<Player> players;

  const ColonyRoster({
    required this.colony,
    required this.owner,
    required this.players,
  });

  /// The colony's GDP: goods sold over the last 7 days.
  double get gdp => colony?.evaluation ?? 0;

  /// How many of [players] are real players.
  int get playerCount => players.where((player) => !player.ai).length;

  int get aiCitizenCount => players.where((player) => player.ai).length;

  /// Groups [players] by the colony they are linked to. Colonies without
  /// players are included. Players without a colony get a group of their own.
  static List<ColonyRoster> group({
    required List<Company> colonies,
    required List<Player> players,
  }) {
    final playersById = {for (final player in players) player.id: player};
    final colonyIds = {for (final colony in colonies) colony.id};
    final playersByColonyId = <int?, List<Player>>{};
    for (final player in players) {
      final linkedId = player.linkedColonyId;
      final colonyId = colonyIds.contains(linkedId) ? linkedId : null;
      playersByColonyId.putIfAbsent(colonyId, () => []).add(player);
    }

    final unlinkedPlayers = playersByColonyId[null];
    return [
      for (final colony in colonies)
        ColonyRoster(
          colony: colony,
          owner: playersById[colony.userId],
          players: playersByColonyId[colony.id] ?? [],
        ),
      if (unlinkedPlayers != null)
        ColonyRoster(colony: null, owner: null, players: unlinkedPlayers),
    ];
  }

  /// This roster narrowed to what matches [query], or null if nothing does.
  /// Every player is kept when the colony or its owner matches.
  ColonyRoster? search(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    bool matches(String? name) =>
        name != null && name.toLowerCase().contains(normalizedQuery);

    if (normalizedQuery.isEmpty ||
        matches(colony?.name) ||
        matches(owner?.name)) {
      return this;
    }

    final matchingPlayers =
        players.where((player) => matches(player.name)).toList();
    if (matchingPlayers.isEmpty) return null;
    return ColonyRoster(colony: colony, owner: owner, players: matchingPlayers);
  }

  /// The owner first, then everyone else from highest to lowest net worth.
  /// [debts] is what each player owes, by player id. Players whose debt is
  /// unknown are placed by their cash.
  List<Player> playersByNetWorth(Map<int, double>? debts) {
    final ownerId = colony?.userId;
    double netWorthOf(Player player) =>
        player.netWorthWithDebt(debts?[player.id] ?? 0);

    return [...players]..sort((a, b) {
      if (a.id == ownerId) return -1;
      if (b.id == ownerId) return 1;
      return netWorthOf(b).compareTo(netWorthOf(a));
    });
  }
}
