import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_role_badge.dart';
import 'package:economycraft/screens/player_overview/widgets/labelled_figure.dart';
import 'package:economycraft/screens/player_overview/widgets/player_networth_chart.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A player's cash, debt and net worth. Opens to show their net worth over time,
/// which loads the first time it does.
class PlayerTile extends StatefulWidget {
  final Player player;

  /// Whether they own the colony they are listed under.
  final bool isOwner;

  /// What they still owe on loans, or null if unknown.
  final double? debt;
  final Future<List<PriceVsTime>> Function(int playerId) loadNetworthHistory;

  const PlayerTile({
    super.key,
    required this.player,
    required this.isOwner,
    required this.debt,
    required this.loadNetworthHistory,
  });

  @override
  State<PlayerTile> createState() => _PlayerTileState();
}

class _PlayerTileState extends State<PlayerTile> {
  static const double _avatarSize = 36;
  static const double _figureWidth = 130;
  static const double _figureGap = 24;

  /// Narrowest the tile can be with the figures beside the name.
  static const double _wideLayoutBreakpoint = 720;
  static final _dateFormat = DateFormat('MMM d, yyyy');

  bool _isExpanded = false;

  /// Null until the tile is first opened.
  Future<List<PriceVsTime>>? _networthFuture;

  /// A new player object means the screen was refreshed.
  @override
  void didUpdateWidget(covariant PlayerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.player, widget.player)) {
      _networthFuture = _isExpanded ? _loadNetworthHistory() : null;
    }
  }

  Future<List<PriceVsTime>> _loadNetworthHistory() =>
      widget.loadNetworthHistory(widget.player.id);

  void _handleExpansionChanged(bool isExpanded) {
    setState(() {
      _isExpanded = isExpanded;
      if (isExpanded) _networthFuture ??= _loadNetworthHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: ExpansionTile(
        onExpansionChanged: _handleExpansionChanged,
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppColors.diamondBlueDark,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: _buildSummary(),
        children: [
          PlayerNetworthChart(networthFuture: _networthFuture),
          const SizedBox(height: 8),
          Text(
            'Joined ${_dateFormat.format(widget.player.createdAt)}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary ────────────────────────────────────────────────────────────────

  Widget _buildSummary() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _wideLayoutBreakpoint) {
          return Row(
            children: [
              Expanded(child: _buildIdentity()),
              const SizedBox(width: 12),
              _buildFigures(isWide: true),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildIdentity(),
            const SizedBox(height: 8),
            _buildFigures(isWide: false),
          ],
        );
      },
    );
  }

  Widget _buildIdentity() {
    final player = widget.player;

    return Row(
      children: [
        _buildAvatar(),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            player.name.isEmpty ? 'Unnamed player' : player.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        CitizenRoleBadge(isOwner: widget.isOwner, isAi: player.ai),
      ],
    );
  }

  Widget _buildAvatar() {
    const fallback = Icon(
      Icons.person,
      size: _avatarSize,
      color: AppColors.textMuted,
    );
    final avatarUrl = widget.player.avatarUrl;
    if (avatarUrl.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        avatarUrl,
        width: _avatarSize,
        height: _avatarSize,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  /// Equal widths, so the figures line up from one player to the next.
  Widget _buildFigures({required bool isWide}) {
    final player = widget.player;
    final debt = widget.debt;
    final netWorth = debt == null ? null : player.netWorthWithDebt(debt);

    final figures = [
      _buildFigure('Cash', player.money, _signColor(player.money)),
      _buildFigure(
        'Debt',
        debt,
        (debt ?? 0) > 0 ? AppColors.errorRedDark : AppColors.textPrimary,
      ),
      _buildFigure('Net worth', netWorth, _signColor(netWorth ?? 0)),
    ];

    return Row(
      mainAxisSize: isWide ? MainAxisSize.min : MainAxisSize.max,
      spacing: isWide ? _figureGap : _figureGap / 2,
      children: [
        for (final figure in figures)
          isWide
              ? SizedBox(width: _figureWidth, child: figure)
              : Expanded(child: figure),
      ],
    );
  }

  /// A dash stands in for an [amount] that isn't known.
  Widget _buildFigure(String label, double? amount, Color color) {
    if (amount == null) {
      return Tooltip(
        message: '$label is not available',
        child: LabelledFigure(
          label: label,
          value: '—',
          color: AppColors.textMuted,
        ),
      );
    }
    return LabelledFigure(
      label: label,
      value: formatWholeCurrency(amount),
      color: color,
    );
  }

  Color _signColor(double amount) =>
      amount < 0 ? AppColors.errorRedDark : AppColors.emeraldGreenDark;
}
