import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/common_widgets/chart_tooltip_card.dart';
import 'package:economycraft/common_widgets/time_series_chart.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/reputation_event_tile.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// A point on the reputation line. [event] is null for the two ends of the
/// range, where nothing happened.
typedef _ReputationPoint = ({DateTime time, int value, ReputationEvent? event});

/// The reputation line and its event feed. Picking an event in either one
/// highlights it in both.
class ReputationHistoryView extends StatefulWidget {
  static const double wideLayoutBreakpoint = 760;
  static const double chartHeight = 320;
  static const double feedHeight = 270;

  final EconomyRange range;

  /// Must not be empty.
  final List<ReputationEvent> newestFirst;

  const ReputationHistoryView({
    super.key,
    required this.range,
    required this.newestFirst,
  });

  @override
  State<ReputationHistoryView> createState() => _ReputationHistoryViewState();
}

class _ReputationHistoryViewState extends State<ReputationHistoryView> {
  static const Color _lineColor = AppColors.warningAmberDark;

  final ScrollController _feedController = ScrollController();

  /// Null shows every category.
  ReputationCategory? _category;
  int? _selectedEventId;

  List<ReputationEvent> get _visibleEvents {
    return [
      for (final event in widget.newestFirst)
        if (_category == null || event.category == _category) event,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < ReputationHistoryView.wideLayoutBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_buildChart(), const SizedBox(height: 16), _buildFeed()],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: _buildChart()),
            const SizedBox(width: 20),
            Expanded(child: _buildFeed()),
          ],
        );
      },
    );
  }

  // ── Selection ──────────────────────────────────────────────────────────────

  void _selectFromChart(ReputationEvent? event) {
    if (event == null) return;
    setState(() {
      _selectedEventId = event.id;
      // Make sure the event is in the feed.
      if (_category != null && event.category != _category) _category = null;
    });
    // Once the feed has rebuilt with the event in it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(event));
  }

  void _scrollTo(ReputationEvent event) {
    if (!mounted || !_feedController.hasClients) return;
    final index = _visibleEvents.indexWhere((e) => e.id == event.id);
    if (index == -1) return;
    final target = index * ReputationEventTile.height;
    _feedController.animateTo(
      target.clamp(0, _feedController.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _selectCategory(ReputationCategory? category) {
    setState(() => _category = category);
    if (_feedController.hasClients) _feedController.jumpTo(0);
  }

  // ── Chart ──────────────────────────────────────────────────────────────────

  Widget _buildChart() {
    final points = _buildPoints();
    final selected = [
      for (final point in points)
        if (point.event != null && point.event!.id == _selectedEventId) point,
    ];

    return TimeSeriesChart(
      height: ReputationHistoryView.chartHeight,
      // Reputation is a whole number, so in-between gridlines go unlabelled.
      formatValue: (value) => value % 1 == 0 ? value.toStringAsFixed(0) : '',
      start: points.first.time,
      end: points.last.time,
      tooltipFor: (index) => _tooltipFor(points[index]),
      onPointTap: (index) => _selectFromChart(points[index].event),
      series: [
        StepLineSeries<_ReputationPoint, DateTime>(
          dataSource: points,
          xValueMapper: (point, _) => point.time,
          yValueMapper: (point, _) => point.value,
          animationDuration: 0,
          color: _lineColor,
          width: TimeSeriesChart.lineWidth,
        ),
        ScatterSeries<_ReputationPoint, DateTime>(
          dataSource: selected,
          xValueMapper: (point, _) => point.time,
          yValueMapper: (point, _) => point.value,
          animationDuration: 0,
          enableTrackball: false,
          color: _lineColor,
          markerSettings: const MarkerSettings(
            isVisible: true,
            width: 14,
            height: 14,
            color: _lineColor,
            borderColor: AppColors.surfaceWhite,
            borderWidth: 2,
          ),
        ),
      ],
    );
  }

  /// Oldest first, with the reputation before the first change carried back
  /// to the start of the range and the latest carried forward to now.
  List<_ReputationPoint> _buildPoints() {
    final oldestFirst = widget.newestFirst.reversed;
    final first = oldestFirst.first;
    final start = widget.range.startDay ?? first.createdAt.toLocal();
    return [
      (time: start, value: first.reputationAfter - first.delta, event: null),
      for (final event in oldestFirst)
        (
          time: event.createdAt.toLocal(),
          value: event.reputationAfter,
          event: event,
        ),
      (
        time: DateTime.now(),
        value: widget.newestFirst.first.reputationAfter,
        event: null,
      ),
    ];
  }

  ChartTooltipContent _tooltipFor(_ReputationPoint point) {
    final event = point.event;
    return ChartTooltipContent(
      title: formatShortDate(point.time),
      lines: [
        ChartLegendItem(
          color: _lineColor,
          label: 'Reputation',
          value: point.value.toString(),
          shape: ChartLegendShape.line,
        ),
      ],
      notes: [if (event != null) '${event.deltaLabel}: ${event.summary}'],
    );
  }

  // ── Feed ───────────────────────────────────────────────────────────────────

  Widget _buildFeed() {
    final events = _visibleEvents;
    final categories = {for (final e in widget.newestFirst) e.category};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _buildCategoryChip('All', null),
            for (final category in ReputationCategory.values)
              if (categories.contains(category))
                _buildCategoryChip(category.label, category),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: ReputationHistoryView.feedHeight,
          child:
              events.isEmpty
                  ? const Center(
                    child: Text(
                      'No changes of this kind.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                  : ListView.builder(
                    controller: _feedController,
                    itemExtent: ReputationEventTile.height,
                    itemCount: events.length,
                    itemBuilder:
                        (context, index) => ReputationEventTile(
                          event: events[index],
                          isSelected: events[index].id == _selectedEventId,
                          onTap:
                              () => setState(
                                () => _selectedEventId = events[index].id,
                              ),
                        ),
                  ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, ReputationCategory? category) {
    final isSelected = _category == category;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
      selected: isSelected,
      onSelected: (_) => _selectCategory(category),
      selectedColor: AppColors.diamondBlueLight,
      backgroundColor: AppColors.surfaceWhite,
      side: BorderSide(
        color: isSelected ? AppColors.diamondBlueDark : AppColors.border,
      ),
    );
  }

  @override
  void dispose() {
    _feedController.dispose();
    super.dispose();
  }
}
