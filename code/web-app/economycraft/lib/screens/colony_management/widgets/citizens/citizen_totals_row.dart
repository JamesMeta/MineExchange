import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_stat_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Colony-wide totals across every citizen, regardless of filters.
class CitizenTotalsRow extends StatelessWidget {
  /// Null while they load.
  final List<ColonyCitizen>? citizens;

  const CitizenTotalsRow({super.key, required this.citizens});

  static const double _narrowTileWidth = 180;
  static const double _wideLayoutBreakpoint = 760;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final isLoading = this.citizens == null;
    final citizens = this.citizens ?? const <ColonyCitizen>[];
    final totalWealth = citizens.fold<double>(
      0,
      (total, citizen) => total + citizen.player.money,
    );
    final totalDebt = citizens.fold<double>(
      0,
      (total, citizen) => total + citizen.totalDebt,
    );
    final behindCount = citizens.where((c) => c.isBehindOnPayments).length;

    final tiles = [
      ColonyStatTile(
        label: 'Citizens',
        isLoading: isLoading,
        value: citizens.length.toString(),
        icon: Icons.groups_outlined,
        colorTheme: AppColorThemes.lapis,
      ),
      ColonyStatTile(
        label: 'Total wealth',
        isLoading: isLoading,
        value: _currencyFormat.format(totalWealth),
        icon: Icons.savings_outlined,
        colorTheme: AppColorThemes.emerald,
      ),
      ColonyStatTile(
        label: 'Total debt',
        isLoading: isLoading,
        value: _currencyFormat.format(totalDebt),
        icon: Icons.request_quote_outlined,
        colorTheme: AppColorThemes.warning,
      ),
      ColonyStatTile(
        label: 'Behind on payments',
        isLoading: isLoading,
        value: '$behindCount of ${citizens.length}',
        icon: Icons.warning_amber_rounded,
        colorTheme:
            behindCount > 0 ? AppColorThemes.error : AppColorThemes.emerald,
      ),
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
}
