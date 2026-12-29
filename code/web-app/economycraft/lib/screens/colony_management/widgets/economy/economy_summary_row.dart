import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/colony_revenue_summary.dart';
import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/colony_trade_entry.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/change_indicator.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_stat_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/gdp_change_indicator.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The headline figures above the charts. Each tile fills in as its own data
/// arrives and shows a dash if it can't be loaded.
class EconomySummaryRow extends StatelessWidget {
  static const double _narrowTileWidth = 220;
  static const double _wideLayoutBreakpoint = 900;
  static const String _missingValue = '—';

  final Company colony;
  final EconomyRange range;
  final Future<ColonyGdpChange?> gdpChangeFuture;
  final Future<ColonyRevenueSummary?> revenueFuture;
  final Future<List<ReputationEvent>?> reputationFuture;
  final Future<List<ColonyTradeEntry>?> tradeFuture;

  const EconomySummaryRow({
    super.key,
    required this.colony,
    required this.range,
    required this.gdpChangeFuture,
    required this.revenueFuture,
    required this.reputationFuture,
    required this.tradeFuture,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _buildGdpTile(),
      _buildRevenueTile(),
      _buildReputationTile(),
      _buildTradeTile(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _wideLayoutBreakpoint) {
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final tile in tiles)
                SizedBox(width: _narrowTileWidth, child: tile),
            ],
          );
        }
        return Row(
          children: [
            for (final (index, tile) in tiles.indexed) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(child: tile),
            ],
          ],
        );
      },
    );
  }

  // ── Tiles ──────────────────────────────────────────────────────────────────

  Widget _buildGdpTile() {
    return FutureBuilder<ColonyGdpChange?>(
      future: gdpChangeFuture,
      builder:
          (context, snapshot) => ColonyStatTile(
            label: 'GDP (7d)',
            value: formatWholeCurrency(colony.evaluation),
            icon: Icons.trending_up,
            colorTheme: AppColorThemes.emerald,
            change: buildGdpChangeIndicator(snapshot.data),
            caption: 'Goods sold over 7 days',
          ),
    );
  }

  Widget _buildRevenueTile() {
    return FutureBuilder<ColonyRevenueSummary?>(
      future: revenueFuture,
      builder: (context, snapshot) {
        final revenue = snapshot.data;
        return ColonyStatTile(
          label: 'Government revenue',
          isLoading: _isFirstLoad(snapshot),
          value:
              revenue == null
                  ? _missingValue
                  : formatWholeCurrency(revenue.total),
          icon: Icons.account_balance_outlined,
          colorTheme: AppColorThemes.diamond,
          caption: 'Tax and tariffs, ${range.description}',
        );
      },
    );
  }

  Widget _buildReputationTile() {
    return FutureBuilder<List<ReputationEvent>?>(
      future: reputationFuture,
      builder: (context, snapshot) {
        final events = snapshot.data;
        final change = events?.fold<int>(0, (total, e) => total + e.delta);
        return ColonyStatTile(
          label: 'Reputation',
          value: colony.reputation.toString(),
          icon: Icons.star_outline,
          colorTheme: AppColorThemes.warning,
          change:
              change == null
                  ? null
                  : ChangeIndicator(
                    change: change,
                    label: change.abs().toString(),
                    tooltip: 'Change over the ${range.description}',
                  ),
          caption: 'Change over ${range.description}',
        );
      },
    );
  }

  Widget _buildTradeTile() {
    return FutureBuilder<List<ColonyTradeEntry>?>(
      future: tradeFuture,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        final totals = entries == null ? null : TradeTotals.of(entries);
        final isDeficit = totals != null && totals.balance < 0;
        return ColonyStatTile(
          label: isDeficit ? 'Trade deficit' : 'Trade balance',
          isLoading: _isFirstLoad(snapshot),
          value:
              totals == null
                  ? _missingValue
                  : formatSignedCurrency(totals.balance),
          icon: Icons.swap_horiz,
          colorTheme: isDeficit ? AppColorThemes.error : AppColorThemes.lapis,
          caption: 'Exports less imports, ${range.description}',
        );
      },
    );
  }

  /// False while refreshing, when the last figures stay up.
  bool _isFirstLoad(AsyncSnapshot<Object?> snapshot) {
    return snapshot.data == null &&
        snapshot.connectionState == ConnectionState.waiting;
  }
}
