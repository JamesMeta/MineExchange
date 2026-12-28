import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/day_buckets.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_colors.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// Everything about one item's trade: its trend, prices, taxes and partners.
class TradeItemDetail extends StatelessWidget {
  final TradeItemSummary item;
  final DayBuckets buckets;
  final VoidCallback onReviewTariffs;

  /// Shown as a back button when the detail replaces the table.
  final VoidCallback? onBack;

  const TradeItemDetail({
    super.key,
    required this.item,
    required this.buckets,
    required this.onReviewTariffs,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTitle(),
          const SizedBox(height: 16),
          _buildTrend(),
          const SizedBox(height: 16),
          ..._buildFigures(),
          const SizedBox(height: 16),
          ..._buildPartners(),
          const SizedBox(height: 16),
          _buildTariffLink(),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            onPressed: onBack,
            tooltip: 'Back to all items',
            icon: const Icon(Icons.arrow_back),
          ),
        MarketProductAvatar(
          imageUrl: item.avatarUrl,
          size: 44,
          backgroundColor: AppColors.surfaceMuted,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            item.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  // ── Trend ──────────────────────────────────────────────────────────────────

  Widget _buildTrend() {
    final totals = TradeTotals.perBucket(item.entries, buckets);
    final indices = List.generate(buckets.length, (index) => index);

    LineSeries<int, DateTime> buildLine(
      Color color,
      double Function(TradeTotals totals) valueOf,
    ) {
      return LineSeries<int, DateTime>(
        dataSource: indices,
        xValueMapper: (index, _) => buckets.endOf(index),
        yValueMapper: (index, _) => valueOf(totals[index]),
        animationDuration: 0,
        color: color,
        width: TimeSeriesChart.lineWidth,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: _buildTradeLines(item.totals),
        ),
        const SizedBox(height: 8),
        TimeSeriesChart(
          height: 170,
          formatValue: formatCompactCurrency,
          start: buckets.axisStart,
          end: buckets.axisEnd,
          minValue: 0,
          tooltipFor:
              (index) => ChartTooltipContent(
                title: buckets.labelOf(index),
                lines: _buildTradeLines(totals[index]),
              ),
          series: [
            buildLine(TradeColors.exports, (totals) => totals.exportValue),
            buildLine(TradeColors.imports, (totals) => totals.importValue),
          ],
        ),
      ],
    );
  }

  /// Used by both the legend and the tooltip.
  List<ChartLegendItem> _buildTradeLines(TradeTotals totals) {
    return [
      ChartLegendItem(
        color: TradeColors.exports,
        label: 'Exports',
        value: formatWholeCurrency(totals.exportValue),
        shape: ChartLegendShape.line,
      ),
      ChartLegendItem(
        color: TradeColors.imports,
        label: 'Imports',
        value: formatWholeCurrency(totals.importValue),
        shape: ChartLegendShape.line,
      ),
    ];
  }

  // ── Figures ────────────────────────────────────────────────────────────────

  List<Widget> _buildFigures() {
    final totals = item.totals;
    final salePrice = totals.averageSalePrice;
    final purchasePrice = totals.averagePurchasePrice;

    return [
      _buildFigure('Balance', formatSignedCurrency(totals.balance)),
      _buildFigure('Sold', '${totals.exportQuantity} units'),
      _buildFigure('Bought', '${totals.importQuantity} units'),
      _buildFigure(
        'Average price sold',
        salePrice == null ? '—' : formatMarketCurrency(salePrice),
      ),
      _buildFigure(
        'Average price paid',
        purchasePrice == null ? '—' : formatMarketCurrency(purchasePrice),
      ),
      _buildFigure(
        'Sales tax you collected',
        formatMarketCurrency(totals.salesTaxCollected),
      ),
      _buildFigure(
        'Tariffs you collected',
        formatMarketCurrency(totals.importTariffs),
      ),
      _buildFigure(
        'Tariffs your exports faced',
        formatMarketCurrency(totals.exportTariffs),
      ),
    ];
  }

  Widget _buildFigure(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ── Partners and tariffs ───────────────────────────────────────────────────

  List<Widget> _buildPartners() {
    return [
      const Text(
        'Trading partners',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 6),
      for (final partner in TradePartnerSummary.groupByPartner(item.entries))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              MarketProductAvatar(
                imageUrl: partner.avatarUrl,
                size: 30,
                borderRadius: 8,
                backgroundColor: AppColors.surfaceMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partner.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      'Sold them ${formatWholeCurrency(partner.totals.exportValue)}'
                      ', bought ${formatWholeCurrency(partner.totals.importValue)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Widget _buildTariffLink() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tariffs apply to everything a colony sells you, not just this '
            'item.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onReviewTariffs,
            icon: const Icon(Icons.gavel_outlined, size: 18),
            label: const Text('Review tariffs'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.diamondBlueDark,
            ),
          ),
        ],
      ),
    );
  }
}
