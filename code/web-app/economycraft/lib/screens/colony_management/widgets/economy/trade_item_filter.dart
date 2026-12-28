import 'package:economycraft/classes/colony_trade_summary.dart';

/// Which items the trade breakdown lists.
enum TradeItemFilter {
  all('All'),
  surplus('Surplus'),
  deficit('Deficit');

  final String label;

  const TradeItemFilter(this.label);

  bool matches(TradeItemSummary item) {
    return switch (this) {
      TradeItemFilter.all => true,
      TradeItemFilter.surplus => item.totals.balance > 0,
      TradeItemFilter.deficit => item.totals.balance < 0,
    };
  }
}

/// How the trade breakdown is ordered.
enum TradeItemSort {
  imbalance('Largest imbalance'),
  exports('Most exported'),
  imports('Most imported'),
  name('Name');

  final String label;

  const TradeItemSort(this.label);

  int compare(TradeItemSummary a, TradeItemSummary b) {
    return switch (this) {
      TradeItemSort.imbalance => b.totals.balance.abs().compareTo(
        a.totals.balance.abs(),
      ),
      TradeItemSort.exports => b.totals.exportValue.compareTo(
        a.totals.exportValue,
      ),
      TradeItemSort.imports => b.totals.importValue.compareTo(
        a.totals.importValue,
      ),
      TradeItemSort.name => a.name.toLowerCase().compareTo(
        b.name.toLowerCase(),
      ),
    };
  }
}
