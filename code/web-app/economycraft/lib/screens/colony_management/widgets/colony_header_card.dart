import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_stat_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/gdp_change_indicator.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Always-visible header: the colony's avatar, name and status badges, and a
/// strip of its key figures.
class ColonyHeaderCard extends StatelessWidget {
  final Company colony;

  /// How GDP moved over the last week, shown beside it once loaded.
  final Future<ColonyGdpChange?> gdpChangeFuture;

  const ColonyHeaderCard({
    super.key,
    required this.colony,
    required this.gdpChangeFuture,
  });

  static const double _avatarSize = 72;
  static const double _wideLayoutBreakpoint = 1100;
  static const double _identityWidth = 340;
  static const double _narrowStatTileWidth = 160;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 0,
  );
  static final _dateFormat = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
          final statTiles = _buildStatTiles();

          if (!isWide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildIdentity(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final tile in statTiles)
                      SizedBox(width: _narrowStatTileWidth, child: tile),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              SizedBox(width: _identityWidth, child: _buildIdentity()),
              const SizedBox(width: 20),
              for (final (index, tile) in statTiles.indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(child: tile),
              ],
            ],
          );
        },
      ),
    );
  }

  // ── Identity ───────────────────────────────────────────────────────────────

  Widget _buildIdentity() {
    return Row(
      children: [
        _buildAvatar(),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                colony.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (colony.verified)
                    _buildBadge(
                      'Verified',
                      Icons.verified,
                      AppColorThemes.diamond,
                    ),
                  colony.isPublic
                      ? _buildBadge(
                        'Public',
                        Icons.public,
                        AppColorThemes.emerald,
                      )
                      : _buildBadge(
                        'Private',
                        Icons.lock_outline,
                        AppColorThemes.warning,
                      ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Founded ${_dateFormat.format(colony.createdAt)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    final fallback = Container(
      width: _avatarSize,
      height: _avatarSize,
      color: AppColors.diamondBlueLight,
      child: const Icon(
        Icons.location_city,
        size: 36,
        color: AppColors.diamondBlueDark,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.diamondBlue, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child:
            colony.avatarUrl.isEmpty
                ? fallback
                : Image.network(
                  colony.avatarUrl,
                  width: _avatarSize,
                  height: _avatarSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }

  Widget _buildBadge(String label, IconData icon, AppColorTheme colorTheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorTheme.primary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorTheme.dark),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: colorTheme.dark)),
        ],
      ),
    );
  }

  // ── Stats ──────────────────────────────────────────────────────────────────

  /// `evaluation` holds the colony's GDP: goods sold over the last 7 days.
  List<Widget> _buildStatTiles() {
    return [
      ColonyStatTile(
        label: 'Reputation',
        value: colony.reputation.toString(),
        icon: Icons.star_outline,
        colorTheme: AppColorThemes.warning,
      ),
      FutureBuilder<ColonyGdpChange?>(
        future: gdpChangeFuture,
        builder:
            (context, snapshot) => ColonyStatTile(
              label: 'GDP (7d)',
              value: _currencyFormat.format(colony.evaluation),
              icon: Icons.trending_up,
              colorTheme: AppColorThemes.emerald,
              change: buildGdpChangeIndicator(snapshot.data),
            ),
      ),
      ColonyStatTile(
        label: 'Tax rate',
        value: _formatTaxRate(colony.taxRate),
        icon: Icons.percent,
        colorTheme: AppColorThemes.diamond,
      ),
      ColonyStatTile(
        label: 'Tax / day',
        value: _currencyFormat.format(colony.taxIncomeDaily),
        icon: Icons.payments_outlined,
        colorTheme: AppColorThemes.emerald,
      ),
      ColonyStatTile(
        label: 'Population',
        value: colony.population.toString(),
        icon: Icons.groups_outlined,
        colorTheme: AppColorThemes.lapis,
      ),
    ];
  }

  /// tax_rate is stored as a fraction, so 0.05 is shown as 5%.
  String _formatTaxRate(double taxRate) {
    return NumberFormat.decimalPercentPattern(decimalDigits: 1).format(taxRate);
  }
}
