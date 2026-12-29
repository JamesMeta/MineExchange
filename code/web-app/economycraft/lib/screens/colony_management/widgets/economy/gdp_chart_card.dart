import 'dart:math' as math;

import 'package:economycraft/classes/ad_campaign_tier.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/ad_campaign.dart';
import 'package:economycraft/classes/modals/colony_history_entry.dart';
import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/chart_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// What the GDP chart draws. [campaigns] and [policyEvents] are null when
/// they could not be loaded; the chart then goes without them.
typedef GdpChartData =
    ({
      EconomyRange range,
      List<ColonyHistoryEntry> history,
      List<AdCampaign>? campaigns,
      List<ColonyPolicyEvent>? policyEvents,
    });

/// GDP over time, with ad campaigns shaded behind it and policy changes
/// marked on the line.
class GdpChartCard extends StatefulWidget {
  final Future<GdpChartData?> dataFuture;

  const GdpChartCard({super.key, required this.dataFuture});

  @override
  State<GdpChartCard> createState() => _GdpChartCardState();
}

class _GdpChartCardState extends State<GdpChartCard> {
  static const Color _gdpColor = AppColors.emeraldGreenDark;
  static const Color _policyColor = AppColors.warningAmberDark;
  static const Color _campaignColor = AppColors.lapisBlue;

  bool _showCampaigns = true;
  bool _showPolicy = true;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'GDP',
      icon: Icons.trending_up,
      colorTheme: AppColorThemes.emerald,
      child: EconomyCardBody<GdpChartData>(
        future: widget.dataFuture,
        skeleton: const SkeletonShimmer(
          child: ChartSkeleton(chartHeight: 300, legendHeight: 34),
        ),
        builder: (context, data) {
          if (data.history.length < 2) {
            return const DashboardEmptyState(
              icon: Icons.show_chart,
              message: 'Not enough history yet. GDP is recorded daily.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildControls(data),
              const SizedBox(height: 12),
              _buildChart(data),
            ],
          );
        },
      ),
    );
  }

  // ── Toggles and legend ─────────────────────────────────────────────────────

  Widget _buildControls(GdpChartData data) {
    final tiers = {
      for (final campaign in data.campaigns ?? const <AdCampaign>[])
        campaign.tier,
    };

    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _buildToggle(
          label: 'Campaigns',
          isOn: _showCampaigns,
          isLoaded: data.campaigns != null,
          onChanged: (isOn) => setState(() => _showCampaigns = isOn),
        ),
        _buildToggle(
          label: 'Policy',
          isOn: _showPolicy,
          isLoaded: data.policyEvents != null,
          onChanged: (isOn) => setState(() => _showPolicy = isOn),
        ),
        const ChartLegendItem(
          color: _gdpColor,
          label: 'Goods sold over the previous 7 days',
          shape: ChartLegendShape.line,
        ),
        if (_showPolicy && _markedEvents(data).isNotEmpty)
          const ChartLegendItem(
            color: _policyColor,
            label: 'Policy change',
            shape: ChartLegendShape.diamond,
          ),
        if (_showCampaigns)
          for (final tier in AdCampaignTier.values)
            if (tiers.contains(tier))
              ChartLegendItem(
                color: _campaignColor.withValues(alpha: _bandOpacity(tier)),
                label: tier.label,
              ),
      ],
    );
  }

  Widget _buildToggle({
    required String label,
    required bool isOn,
    required bool isLoaded,
    required ValueChanged<bool> onChanged,
  }) {
    return FilterChip(
      label: Text(label),
      tooltip: isLoaded ? null : 'Could not be loaded',
      selected: isOn && isLoaded,
      onSelected: isLoaded ? onChanged : null,
      selectedColor: AppColors.diamondBlueLight,
      backgroundColor: AppColors.surfaceWhite,
      checkmarkColor: AppColors.diamondBlueDark,
      side: BorderSide(
        color: isOn && isLoaded ? AppColors.diamondBlueDark : AppColors.border,
      ),
    );
  }

  // ── Chart ──────────────────────────────────────────────────────────────────

  Widget _buildChart(GdpChartData data) {
    final history = data.history;
    final start = data.range.startDay ?? history.first.recordedAt;
    final end = DateTime.now();
    final events = _showPolicy ? _markedEvents(data) : <ColonyPolicyEvent>[];
    final campaigns =
        _showCampaigns ? data.campaigns ?? <AdCampaign>[] : <AdCampaign>[];

    return TimeSeriesChart(
      height: 300,
      formatValue: formatCompactCurrency,
      start: start,
      end: end,
      minValue: 0,
      timeBands: [
        for (final campaign in campaigns)
          PlotBand(
            start:
                campaign.startedAt.isBefore(start) ? start : campaign.startedAt,
            end: campaign.endsAt.isAfter(end) ? end : campaign.endsAt,
            color: _campaignColor,
            opacity: _bandOpacity(campaign.tier),
          ),
      ],
      tooltipFor: (index) => _tooltipFor(history, index, campaigns, events),
      series: [
        AreaSeries<ColonyHistoryEntry, DateTime>(
          dataSource: history,
          xValueMapper: (entry, _) => entry.recordedAt,
          yValueMapper: (entry, _) => entry.gdp,
          animationDuration: 0,
          color: _gdpColor.withValues(alpha: 0.1),
          borderColor: _gdpColor,
          borderWidth: TimeSeriesChart.lineWidth,
          borderDrawMode: BorderDrawMode.top,
        ),
        ScatterSeries<ColonyPolicyEvent, DateTime>(
          dataSource: events,
          xValueMapper: (event, _) => event.createdAt.toLocal(),
          yValueMapper: (event, _) => _gdpAt(history, event.createdAt),
          animationDuration: 0,
          enableTrackball: false,
          color: _policyColor,
          markerSettings: const MarkerSettings(
            isVisible: true,
            shape: DataMarkerType.diamond,
            width: 13,
            height: 13,
            color: _policyColor,
            borderColor: AppColors.surfaceWhite,
            borderWidth: 2,
          ),
        ),
      ],
    );
  }

  /// The day's GDP, the campaigns that were running, and the policy changes
  /// closest to that day.
  ChartTooltipContent _tooltipFor(
    List<ColonyHistoryEntry> history,
    int index,
    List<AdCampaign> campaigns,
    List<ColonyPolicyEvent> events,
  ) {
    final entry = history[index];
    final runningCampaigns = campaigns.where(
      (campaign) =>
          !campaign.startedAt.isAfter(entry.recordedAt) &&
          campaign.endsAt.isAfter(entry.recordedAt),
    );
    return ChartTooltipContent(
      title: formatShortDate(entry.recordedAt),
      lines: [
        ChartLegendItem(
          color: _gdpColor,
          label: 'GDP',
          value: formatWholeCurrency(entry.gdp),
          shape: ChartLegendShape.line,
        ),
      ],
      notes: [
        for (final event in events)
          if (_nearestIndex(history, event.createdAt) == index)
            event.description,
        for (final campaign in runningCampaigns)
          '${campaign.tier?.label ?? 'Campaign'} running until '
              '${formatShortDate(campaign.endsAt)}',
      ],
    );
  }

  // ── Placing events ─────────────────────────────────────────────────────────

  /// Policy changes to mark. Campaigns are left out, as they are shaded.
  List<ColonyPolicyEvent> _markedEvents(GdpChartData data) {
    return [
      for (final event in data.policyEvents ?? const <ColonyPolicyEvent>[])
        if (!event.eventType.isAdCampaign) event,
    ];
  }

  /// Stronger shading for bigger campaigns.
  double _bandOpacity(AdCampaignTier? tier) {
    return switch (tier) {
      AdCampaignTier.major => 0.28,
      AdCampaignTier.medium => 0.17,
      _ => 0.08,
    };
  }

  int _nearestIndex(List<ColonyHistoryEntry> history, DateTime moment) {
    var nearest = 0;
    for (var i = 1; i < history.length; i++) {
      final distance = history[i].recordedAt.difference(moment).abs();
      final best = history[nearest].recordedAt.difference(moment).abs();
      if (distance < best) nearest = i;
    }
    return nearest;
  }

  /// GDP at [moment] read off the line, so markers sit exactly on it.
  double _gdpAt(List<ColonyHistoryEntry> history, DateTime moment) {
    final next = history.indexWhere(
      (entry) => entry.recordedAt.isAfter(moment),
    );
    if (next == -1) return history.last.gdp;
    if (next == 0) return history.first.gdp;

    final before = history[next - 1];
    final after = history[next];
    final span = after.recordedAt.difference(before.recordedAt).inSeconds;
    final elapsed = moment.difference(before.recordedAt).inSeconds;
    final progress = elapsed / math.max(1, span);
    return before.gdp + (after.gdp - before.gdp) * progress;
  }
}
