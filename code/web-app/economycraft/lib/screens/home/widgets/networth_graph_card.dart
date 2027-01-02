import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Window of networth history shown on the graph's X axis.
enum _NetworthTimeRange {
  oneWeek('1W', 7, null),
  oneMonth('1M', 30, Duration(days: 1)),
  threeMonths('3M', 90, Duration(days: 3)),
  sixMonths('6M', 180, Duration(days: 7)),
  oneYear('1Y', 365, Duration(days: 14)),
  allTime('All', -1, null);

  const _NetworthTimeRange(this.label, this.days, this.bucket);

  final String label;

  /// Number of days of history to display. -1 means show everything.
  final int days;

  /// Window that points are averaged over to smooth the line. `null` plots
  /// the raw points (1W) or sizes the window from the data's span (All).
  final Duration? bucket;
}

/// Large block plotting the player's networth over time, with a selectable
/// time range and the change across that range.
class NetworthGraphCard extends StatefulWidget {
  final Future<List<PriceVsTime>?> networthFuture;
  final VoidCallback onRetry;

  const NetworthGraphCard({
    super.key,
    required this.networthFuture,
    required this.onRetry,
  });

  @override
  State<NetworthGraphCard> createState() => _NetworthGraphCardState();
}

class _NetworthGraphCardState extends State<NetworthGraphCard> {
  static const double _chartHeight = 320;

  /// Most points the "All" range plots after smoothing.
  static const int _maxAllTimePoints = 60;

  /// Above this many points, per-point markers and value labels are hidden.
  static const int _maxLabelledPoints = 15;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  _NetworthTimeRange _selectedRange = _NetworthTimeRange.oneMonth;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Net Worth',
      icon: Icons.show_chart,
      colorTheme: AppColorThemes.emerald,
      child: FutureContent<List<PriceVsTime>>(
        future: widget.networthFuture,
        skeleton: const DashboardLoadingPlaceholder(height: _chartHeight),
        error: LoadErrorMessage(
          message: 'Could not load your net worth history.',
          onRetry: widget.onRetry,
        ),
        builder: (context, history) {
          final data = _applyTimeRange(history);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSummaryRow(data),
              const SizedBox(height: 12),
              _buildTimeRangeSelector(),
              const SizedBox(height: 8),
              SizedBox(height: _chartHeight, child: _buildChart(data)),
            ],
          );
        },
      ),
    );
  }

  // ── Summary ───────────────────────────────────────────────────────────────

  Widget _buildSummaryRow(List<PriceVsTime> data) {
    if (data.isEmpty) return const SizedBox.shrink();

    final current = data.last.price;
    final change = current - data.first.price;
    final changePercent =
        data.first.price == 0 ? 0.0 : change / data.first.price.abs() * 100;
    final isPositive = change >= 0;
    final changeColor =
        isPositive ? AppColors.emeraldGreenDark : AppColors.errorRedDark;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(
          _currencyFormat.format(current),
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        // A single point has nothing to compare with.
        if (data.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 14,
                  color: changeColor,
                ),
                Text(
                  '${_currencyFormat.format(change.abs())} '
                  '(${changePercent.abs().toStringAsFixed(2)}%) '
                  '${_selectedRange == _NetworthTimeRange.allTime ? 'all time' : 'past ${_selectedRange.label}'}',
                  style: TextStyle(fontSize: 13, color: changeColor),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Time Range Selector ───────────────────────────────────────────────────

  Widget _buildTimeRangeSelector() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children:
          _NetworthTimeRange.values.map((range) {
            final isSelected = range == _selectedRange;
            return ChoiceChip(
              label: Text(
                range.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: AppColors.emeraldGreenDark,
              backgroundColor: AppColors.surfaceMuted,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              onSelected: (_) => _onRangeChanged(range),
            );
          }).toList(),
    );
  }

  // ── Chart ─────────────────────────────────────────────────────────────────

  Widget _buildChart(List<PriceVsTime> data) {
    if (data.isEmpty) {
      return const Center(
        child: DashboardEmptyState(
          icon: Icons.timeline,
          message: 'No net worth history for this time range yet.',
        ),
      );
    }

    final chartData = _smooth(data);
    final isSparse = chartData.length <= _maxLabelledPoints;

    return Linegraph1Widget(
      title: '',
      subtitle: 'Net Worth',
      data: chartData,
      xAxisLabel: 'Date',
      yAxisLabel: 'Net Worth (\$)',
      color: AppColors.emeraldGreenDark,
      showMarkers: isSparse,
      showDataLabels: isSparse,
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _onRangeChanged(_NetworthTimeRange range) {
    setState(() {
      _selectedRange = range;
    });
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  /// Trims the full networth history to the selected [_NetworthTimeRange].
  List<PriceVsTime> _applyTimeRange(List<PriceVsTime> all) {
    if (all.isEmpty || _selectedRange == _NetworthTimeRange.allTime) {
      return all;
    }

    final cutoff = DateTime.now().subtract(Duration(days: _selectedRange.days));
    return all.where((point) => point.time.isAfter(cutoff)).toList();
  }

  /// Averages the ranged data into buckets sized for the selected range, so
  /// longer ranges show the trend instead of every fluctuation.
  List<PriceVsTime> _smooth(List<PriceVsTime> ranged) {
    if (ranged.length < 2) return ranged;

    final bucket =
        _selectedRange == _NetworthTimeRange.allTime
            ? _allTimeBucket(ranged)
            : _selectedRange.bucket;
    if (bucket == null) return ranged;

    return PriceVsTime.downsample(ranged, bucket);
  }

  /// Bucket size that keeps the whole history to about [_maxAllTimePoints].
  Duration? _allTimeBucket(List<PriceVsTime> ranged) {
    if (ranged.length <= _maxAllTimePoints) return null;

    final span = ranged.last.time.difference(ranged.first.time);
    final bucketHours = (span.inHours / _maxAllTimePoints).ceil();
    return Duration(hours: bucketHours < 1 ? 1 : bucketHours);
  }
}
