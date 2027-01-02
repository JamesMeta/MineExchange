import 'package:economycraft/classes/ad_campaign_order.dart';
import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/campaign_cost_breakdown.dart';
import 'package:economycraft/screens/colony_management/widgets/marketing/campaign_tier_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Lets the owner pick a campaign tier and its dates, see what it will cost,
/// and launch it.
class CampaignPlannerCard extends StatefulWidget {
  /// How far ahead a campaign can be booked.
  static const int maxDaysAhead = 365;

  final int population;

  /// The colony's running and scheduled campaigns, used to stop more than
  /// [AdCampaign.maxOverlapping] running on the same day.
  final Future<List<AdCampaign>?> campaignsFuture;

  /// Loads today's economy-wide cost multiplier, or null if it could not be
  /// loaded.
  final Future<double?> Function() loadCostMultiplier;

  /// Charges the owner and saves the campaign.
  final Future<CampaignLaunchResult> Function(AdCampaignOrder order) onLaunch;

  const CampaignPlannerCard({
    super.key,
    required this.population,
    required this.campaignsFuture,
    required this.loadCostMultiplier,
    required this.onLaunch,
  });

  @override
  State<CampaignPlannerCard> createState() => _CampaignPlannerCardState();
}

class _CampaignPlannerCardState extends State<CampaignPlannerCard>
    with SnackbarService {
  static const double _wideLayoutBreakpoint = 720;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat.yMMMd();

  AdCampaignTier _tier = AdCampaignTier.minor;
  DateTimeRange? _dates;
  double? _costMultiplier;
  bool _isLoadingMultiplier = true;
  bool _isLaunching = false;
  String? _launchError;
  List<AdCampaign> _bookedCampaigns = const [];

  @override
  void initState() {
    super.initState();
    _loadCostMultiplier();
    _listenForCampaigns();
  }

  /// The section reloads the campaigns after a launch, which hands over a new
  /// future.
  @override
  void didUpdateWidget(covariant CampaignPlannerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.campaignsFuture != widget.campaignsFuture) {
      _listenForCampaigns();
    }
  }

  /// Whether the picked dates already have the most campaigns allowed on
  /// some day.
  bool get _datesAreFull {
    final dates = _dates;
    if (dates == null) return false;
    final peak = AdCampaign.peakOverlap(
      _bookedCampaigns,
      DateUtils.dateOnly(dates.start),
      DateUtils.dateOnly(dates.end),
    );
    return peak >= AdCampaign.maxOverlapping;
  }

  /// The priced campaign, or null until the dates and multiplier are known.
  AdCampaignOrder? get _order {
    final dates = _dates;
    final costMultiplier = _costMultiplier;
    if (dates == null || costMultiplier == null) return null;
    return AdCampaignOrder(
      tier: _tier,
      startDate: dates.start,
      endDate: dates.end,
      population: widget.population,
      costMultiplier: costMultiplier,
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _listenForCampaigns() async {
    final future = widget.campaignsFuture;
    final campaigns = await future;
    // Ignore a load that was replaced while it was running.
    if (!mounted || future != widget.campaignsFuture) return;
    setState(() => _bookedCampaigns = campaigns ?? const []);
  }

  Future<void> _loadCostMultiplier() async {
    setState(() => _isLoadingMultiplier = true);
    final costMultiplier = await widget.loadCostMultiplier();
    if (!mounted) return;
    setState(() {
      _costMultiplier = costMultiplier;
      _isLoadingMultiplier = false;
    });
  }

  Future<void> _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(
        const Duration(days: CampaignPlannerCard.maxDaysAhead),
      ),
      initialDateRange: _dates,
      helpText: 'Campaign start and end dates',
      saveText: 'Done',
    );
    if (!mounted || picked == null) return;
    setState(() {
      _dates = picked;
      _launchError = null;
    });
  }

  Future<void> _confirmAndLaunch(AdCampaignOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (_) => ConfirmationDialogWidget(
            title: 'Launch ${order.tier.label.toLowerCase()}?',
            content:
                '${_currencyFormat.format(order.totalCost)} will be taken '
                'from your balance now for ${order.days} '
                '${order.days == 1 ? 'day' : 'days'} of advertising, '
                '${_dateFormat.format(order.startDate)} to '
                '${_dateFormat.format(order.endDate)}.',
            confirmButtonText: 'Launch',
            cancelButtonText: 'Cancel',
          ),
    );
    if (!mounted || confirmed != true) return;

    setState(() {
      _isLaunching = true;
      _launchError = null;
    });
    final result = await widget.onLaunch(order);
    if (!mounted) return;

    setState(() {
      _isLaunching = false;
      _launchError = switch (result) {
        CampaignLaunchResult.launched => null,
        CampaignLaunchResult.tooManyOverlapping =>
          'You already have ${AdCampaign.maxOverlapping} campaigns on some '
              'of these days. Pick other dates.',
        CampaignLaunchResult.insufficientFunds =>
          'You don\'t have enough money for this campaign.',
        CampaignLaunchResult.priceChanged =>
          'The price has changed and you were not charged. Check the new '
              'price and try again, or reload the page if it looks the same.',
        CampaignLaunchResult.failed =>
          'The campaign could not be launched and you were not charged. '
              'Please try again.',
        CampaignLaunchResult.unconfirmed =>
          'We could not confirm whether the campaign was launched. Check your '
              'campaigns and balance before trying again.',
      };
      if (result == CampaignLaunchResult.launched) _dates = null;
    });
    if (result == CampaignLaunchResult.priceChanged) _loadCostMultiplier();
    if (result == CampaignLaunchResult.launched) {
      showSuccessSnackbar(
        context,
        'Your ${order.tier.label.toLowerCase()} is booked.',
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return DashboardCard(
      title: 'Start a campaign',
      icon: Icons.campaign_outlined,
      colorTheme: AppColorThemes.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Campaigns make your colony\'s listings more visible to AI '
            'buyers. Prices are per day, and grow by 10% for each AI '
            'citizen above 5.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _buildTierCards(),
          const SizedBox(height: 20),
          _buildDatePicker(order),
          const SizedBox(height: 16),
          if (!_isLoadingMultiplier && _costMultiplier == null)
            _buildMultiplierError()
          else if (order != null && order.days > 0)
            CampaignCostBreakdown(order: order),
          if (_datesAreFull) ...[
            const SizedBox(height: 12),
            const Text(
              'You already have ${AdCampaign.maxOverlapping} campaigns '
              'running on some of these days, the most allowed at once. '
              'Pick dates when one has ended.',
              style: TextStyle(fontSize: 13, color: AppColors.errorRedDark),
            ),
          ],
          if (_launchError != null) ...[
            const SizedBox(height: 12),
            Text(
              _launchError!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.errorRedDark,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: _buildLaunchButton(order),
          ),
        ],
      ),
    );
  }

  /// Three cards side by side when there's room, stacked otherwise.
  Widget _buildTierCards() {
    final cards = [
      for (final tier in AdCampaignTier.values)
        CampaignTierCard(
          tier: tier,
          dailyCost:
              _costMultiplier == null
                  ? null
                  : tier.dailyCost(
                    population: widget.population,
                    costMultiplier: _costMultiplier!,
                  ),
          isLoading: _isLoadingMultiplier && _costMultiplier == null,
          isSelected: tier == _tier,
          onSelected: () => setState(() => _tier = tier),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _wideLayoutBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final card in cards) ...[card, const SizedBox(height: 12)],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDatePicker(AdCampaignOrder? order) {
    final dates = _dates;
    final String summary;
    if (dates == null) {
      summary = 'No dates picked yet';
    } else if (order != null && order.days == 0) {
      summary = 'Pick an end date after the start date';
    } else {
      final days = order?.days ?? 0;
      summary =
          '${_dateFormat.format(dates.start)} → '
          '${_dateFormat.format(dates.end)} · $days '
          '${days == 1 ? 'day' : 'days'}';
    }
    final isInvalid = order != null && order.days == 0;

    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: _isLaunching ? null : _pickDates,
          icon: const Icon(Icons.date_range_outlined, size: 20),
          label: Text(dates == null ? 'Pick dates' : 'Change dates'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.emeraldGreenDark,
            side: const BorderSide(color: AppColors.emeraldGreenBorder),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            summary,
            style: TextStyle(
              fontSize: 14,
              color: isInvalid ? AppColors.errorRedDark : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultiplierError() {
    return Row(
      children: [
        const Icon(Icons.error_outline, color: AppColors.errorRedDark),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Today\'s prices could not be loaded.',
            style: TextStyle(fontSize: 14, color: AppColors.errorRedDark),
          ),
        ),
        TextButton(
          onPressed: _loadCostMultiplier,
          child: const Text('Try again'),
        ),
      ],
    );
  }

  Widget _buildLaunchButton(AdCampaignOrder? order) {
    final canLaunch =
        order != null && order.days > 0 && !_datesAreFull && !_isLaunching;

    return FilledButton.icon(
      onPressed: canLaunch ? () => _confirmAndLaunch(order) : null,
      icon:
          _isLaunching
              ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
              : const Icon(Icons.rocket_launch_outlined, size: 20),
      label: Text(
        order != null && order.days > 0
            ? 'Launch for ${_currencyFormat.format(order.totalCost)}'
            : 'Launch campaign',
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.emeraldGreenDark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    );
  }
}
