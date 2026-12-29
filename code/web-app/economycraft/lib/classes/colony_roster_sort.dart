import 'package:economycraft/classes/colony_roster.dart';

/// Orders the colonies on the player overview can be listed in.
enum ColonyRosterSort {
  highestGdp('Highest GDP'),
  lowestGdp('Lowest GDP'),
  mostPlayers('Most players'),
  alphabetical('A to Z'),
  reverseAlphabetical('Z to A');

  final String label;

  const ColonyRosterSort(this.label);

  /// Sorted copy of [rosters]. Players without a colony always come last.
  List<ColonyRoster> apply(List<ColonyRoster> rosters) {
    return [...rosters]..sort((a, b) {
      if (a.colony == null) return 1;
      if (b.colony == null) return -1;
      return switch (this) {
        highestGdp => b.gdp.compareTo(a.gdp),
        lowestGdp => a.gdp.compareTo(b.gdp),
        mostPlayers => b.players.length.compareTo(a.players.length),
        alphabetical => _nameOf(a).compareTo(_nameOf(b)),
        reverseAlphabetical => _nameOf(b).compareTo(_nameOf(a)),
      };
    });
  }

  String _nameOf(ColonyRoster roster) =>
      roster.colony?.name.toLowerCase() ?? '';
}
