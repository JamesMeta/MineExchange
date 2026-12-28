import 'dart:math' as math;

import 'package:economycraft/classes/colony_trade_summary.dart';
import 'package:economycraft/screens/colony_management/widgets/economy/trade_item_row.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Exports, imports and balance of every item in [items], in that order.
/// Scrolls sideways when it is too narrow for its columns.
class TradeItemsTable extends StatelessWidget {
  static const double _minWidth = 520;

  final List<TradeItemSummary> items;
  final int? selectedItemId;
  final ValueChanged<TradeItemSummary> onItemSelected;

  const TradeItemsTable({
    super.key,
    required this.items,
    required this.selectedItemId,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No items match.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    return LayoutBuilder(
      builder:
          (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: math.max(_minWidth, constraints.maxWidth),
              child: Column(
                children: [_buildHeader(), Expanded(child: _buildRows())],
              ),
            ),
          ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.surfaceMuted,
      padding: TradeTableLayout.rowPadding,
      child: Row(
        children: [
          const Expanded(child: Text('Item', style: _headerStyle)),
          for (final label in ['Exports', 'Imports', 'Balance'])
            SizedBox(
              width: TradeTableLayout.amountWidth,
              child: Text(
                label,
                textAlign: TextAlign.right,
                style: _headerStyle,
              ),
            ),
          const SizedBox(width: 10 + TradeTableLayout.balanceBarWidth),
        ],
      ),
    );
  }

  static const _headerStyle = TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  Widget _buildRows() {
    final largestBalance = items
        .map((item) => item.totals.balance.abs())
        .reduce(math.max);

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder:
          (_, __) => const Divider(height: 1, color: AppColors.divider),
      itemBuilder:
          (context, index) => TradeItemRow(
            item: items[index],
            largestBalance: largestBalance,
            isSelected: items[index].marketItemId == selectedItemId,
            onTap: () => onItemSelected(items[index]),
          ),
    );
  }
}
