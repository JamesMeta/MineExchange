import 'package:economycraft/classes/colony_roster.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_avatar.dart';
import 'package:economycraft/screens/player_overview/widgets/labelled_figure.dart';
import 'package:economycraft/screens/player_overview/widgets/player_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A colony's name, owner and GDP. Opens to show its players, and loads their
/// debts the first time it does.
class ColonyRosterCard extends StatefulWidget {
  final ColonyRoster roster;

  /// The full list [roster] came from. Only a refresh replaces it.
  final List<ColonyRoster> loadedRosters;
  final Future<Map<int, double>?> Function() loadDebts;
  final Future<List<PriceVsTime>> Function(int playerId) loadNetworthHistory;

  const ColonyRosterCard({
    super.key,
    required this.roster,
    required this.loadedRosters,
    required this.loadDebts,
    required this.loadNetworthHistory,
  });

  @override
  State<ColonyRosterCard> createState() => _ColonyRosterCardState();
}

class _ColonyRosterCardState extends State<ColonyRosterCard> {
  static const double _avatarSize = 48;

  bool _isExpanded = false;

  /// Null until the card is first opened.
  Future<Map<int, double>?>? _debtsFuture;

  /// Searching and sorting keep the same loaded list, so a new one means the
  /// screen was refreshed and the debts are out of date.
  @override
  void didUpdateWidget(covariant ColonyRosterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.loadedRosters, widget.loadedRosters)) {
      _debtsFuture = _isExpanded ? widget.loadDebts() : null;
    }
  }

  void _handleExpansionChanged(bool isExpanded) {
    setState(() {
      _isExpanded = isExpanded;
      if (isExpanded) _debtsFuture ??= widget.loadDebts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ExpansionTile(
        onExpansionChanged: _handleExpansionChanged,
        shape: const Border(),
        collapsedShape: const Border(),
        backgroundColor: AppColors.surfaceLight,
        iconColor: AppColors.diamondBlueDark,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: _buildHeader(),
        children: [
          if (widget.roster.players.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'No players have joined this colony.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            _buildPlayers(),
        ],
      ),
    );
  }

  /// Waits for the debts, because net worth and the order depend on them.
  /// After a refresh the old figures stay up until the new ones arrive.
  Widget _buildPlayers() {
    return FutureBuilder<Map<int, double>?>(
      future: _debtsFuture,
      builder: (context, snapshot) {
        final debts = snapshot.data;
        if (debts == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          return SkeletonShimmer(
            child: ListSkeleton(
              rowCount: widget.roster.players.length,
              rowHeight: 64,
              avatarSize: 36,
            ),
          );
        }

        return Column(
          children: [
            for (final player in widget.roster.playersByNetWorth(debts))
              Padding(
                key: ValueKey(player.id),
                padding: const EdgeInsets.only(top: 8),
                child: PlayerTile(
                  player: player,
                  debt: debts?[player.id],
                  isOwner: player.id == widget.roster.colony?.userId,
                  loadNetworthHistory: widget.loadNetworthHistory,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildHeader() {
    final colony = widget.roster.colony;

    return Row(
      children: [
        ColonyAvatar(avatarUrl: colony?.avatarUrl ?? '', size: _avatarSize),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                colony?.name ?? 'No colony',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (colony != null) _buildOwner(),
              Text(
                _playerCountLabel(),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (colony != null) ...[
          const SizedBox(width: 12),
          LabelledFigure(
            label: 'GDP (7d)',
            value: formatWholeCurrency(widget.roster.gdp),
            valueSize: 20,
            color: AppColors.emeraldGreenDark,
          ),
        ],
      ],
    );
  }

  Widget _buildOwner() {
    return Row(
      children: [
        const Icon(
          Icons.workspace_premium,
          size: 16,
          color: AppColors.warningAmberDark,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'Owner: ${widget.roster.owner?.name ?? 'Unknown'}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }

  String _playerCountLabel() {
    final playerCount = widget.roster.playerCount;
    final aiCitizenCount = widget.roster.aiCitizenCount;
    return [
      playerCount == 1 ? '1 player' : '$playerCount players',
      if (aiCitizenCount > 0)
        aiCitizenCount == 1 ? '1 AI citizen' : '$aiCitizenCount AI citizens',
    ].join(' · ');
  }
}
