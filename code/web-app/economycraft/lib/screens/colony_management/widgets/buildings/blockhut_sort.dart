import 'package:economycraft/classes/blockhut.dart';
import 'package:flutter/material.dart';

/// The orders the Buildings grid can be shown in. Ties fall back to name
/// order so the grid never shuffles between rebuilds.
enum BlockhutSort {
  relevance('Most relevant', Icons.star_outline),
  alphabetical('Name (A–Z)', Icons.sort_by_alpha),
  lowestPrice('Lowest price', Icons.arrow_upward),
  highestPrice('Highest price', Icons.arrow_downward);

  final String label;
  final IconData icon;

  const BlockhutSort(this.label, this.icon);

  /// A sorted copy of [blockhuts]; the original list is left as is.
  List<Blockhut> apply(List<Blockhut> blockhuts) {
    return [...blockhuts]..sort(_compare);
  }

  int _compare(Blockhut a, Blockhut b) {
    final primary = switch (this) {
      BlockhutSort.relevance => b.relevance.compareTo(a.relevance),
      BlockhutSort.alphabetical => 0,
      BlockhutSort.lowestPrice => a.price.compareTo(b.price),
      BlockhutSort.highestPrice => b.price.compareTo(a.price),
    };
    return primary != 0 ? primary : a.name.compareTo(b.name);
  }
}
