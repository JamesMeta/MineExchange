import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/classes/day_buckets.dart';
import 'package:economycraft/classes/economy_range.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_card_body.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/economy_range_bar.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_balance_chart_card.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_item_detail.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_item_filter.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_items_skeleton.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_items_table.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Trade broken down by market item. Picking an item opens its details beside
/// the table, or in place of it on narrow screens.
class TradeByItemDialog extends StatefulWidget {
  final EconomyRange initialRange;
  final Future<TradeChartData?> Function(EconomyRange range) loadTrade;

  /// Called after the dialog closes itself.
  final VoidCallback onReviewTariffs;

  const TradeByItemDialog({
    super.key,
    required this.initialRange,
    required this.loadTrade,
    required this.onReviewTariffs,
  });

  @override
  State<TradeByItemDialog> createState() => _TradeByItemDialogState();
}

class _TradeByItemDialogState extends State<TradeByItemDialog> {
  static const double _maxWidth = 1040;
  static const double _maxHeight = 720;
  static const double _sideBySideBreakpoint = 860;
  static const double _detailWidth = 380;

  late EconomyRange _range;
  late Future<TradeChartData?> _tradeFuture;
  TradeItemFilter _filter = TradeItemFilter.all;
  TradeItemSort _sort = TradeItemSort.imbalance;
  String _search = '';
  int? _selectedItemId;

  @override
  void initState() {
    super.initState();
    _range = widget.initialRange;
    _tradeFuture = widget.loadTrade(_range);
  }

  void _changeRange(EconomyRange range) {
    if (range == _range) return;
    setState(() {
      _range = range;
      _tradeFuture = widget.loadTrade(range);
    });
  }

  void _reviewTariffs() {
    Navigator.of(context).pop();
    widget.onReviewTariffs();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceWhite,
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: _maxWidth,
          maxHeight: _maxHeight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            _buildControls(),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: EconomyCardBody<TradeChartData>(
                future: _tradeFuture,
                fillsHeight: true,
                skeleton: const TradeItemsSkeleton(),
                builder: (context, data) => _buildBody(data),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 10, 4),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Trade by item',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Close',
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: InputDecoration(
                hintText: 'Search items',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          EconomyRangeBar(selectedRange: _range, onRangeChanged: _changeRange),
          Wrap(
            spacing: 8,
            children: [
              for (final filter in TradeItemFilter.values)
                ChoiceChip(
                  label: Text(filter.label),
                  selected: filter == _filter,
                  onSelected: (_) => setState(() => _filter = filter),
                  selectedColor: AppColors.diamondBlueLight,
                  backgroundColor: AppColors.surfaceWhite,
                  side: BorderSide(
                    color:
                        filter == _filter
                            ? AppColors.diamondBlueDark
                            : AppColors.border,
                  ),
                ),
            ],
          ),
          DropdownButton<TradeItemSort>(
            value: _sort,
            underline: const SizedBox.shrink(),
            onChanged: (sort) => setState(() => _sort = sort ?? _sort),
            items: [
              for (final sort in TradeItemSort.values)
                DropdownMenuItem(value: sort, child: Text(sort.label)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody(TradeChartData data) {
    if (data.entries.isEmpty) {
      return const Center(
        child: DashboardEmptyState(
          icon: Icons.swap_horiz,
          message: 'No trade with other colonies in this range.',
        ),
      );
    }

    final items = TradeItemSummary.groupByItem(data.entries);
    final table = TradeItemsTable(
      items: _visibleItems(items),
      selectedItemId: _selectedItemId,
      onItemSelected: (item) {
        setState(() => _selectedItemId = item.marketItemId);
      },
    );
    TradeItemSummary? selectedItem;
    for (final item in items) {
      if (item.marketItemId == _selectedItemId) selectedItem = item;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSideBySide = constraints.maxWidth >= _sideBySideBreakpoint;
        if (!isSideBySide) {
          return selectedItem == null
              ? table
              : _buildDetail(selectedItem, data, canGoBack: true);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: table),
            const VerticalDivider(width: 1, color: AppColors.divider),
            SizedBox(
              width: _detailWidth,
              child:
                  selectedItem == null
                      ? const Center(
                        child: DashboardEmptyState(
                          icon: Icons.touch_app_outlined,
                          message: 'Pick an item to see its details.',
                        ),
                      )
                      : _buildDetail(selectedItem, data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetail(
    TradeItemSummary item,
    TradeChartData data, {
    bool canGoBack = false,
  }) {
    return TradeItemDetail(
      item: item,
      buckets: DayBuckets.forRange(
        data.range,
        dataDays: data.entries.map((entry) => entry.day),
        lastDay: economyToday(),
      ),
      onReviewTariffs: _reviewTariffs,
      onBack: canGoBack ? () => setState(() => _selectedItemId = null) : null,
    );
  }

  // ── Items ──────────────────────────────────────────────────────────────────

  List<TradeItemSummary> _visibleItems(List<TradeItemSummary> items) {
    final search = _search.trim().toLowerCase();
    return items
        .where(
          (item) =>
              _filter.matches(item) && item.name.toLowerCase().contains(search),
        )
        .toList()
      ..sort(_sort.compare);
  }
}
