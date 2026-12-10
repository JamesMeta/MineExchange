import 'package:economycraft/classes/starting_loan_option.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Selectable card describing a starting loan's terms and starter items.
///
/// Expands to fill the height it is given so cards in the same row line up;
/// the select button stays pinned to the bottom and shorter cards fill with
/// whitespace. Must be placed under a bounded height (e.g. [IntrinsicHeight]).
class LoanOptionCard extends StatelessWidget {
  final StartingLoanOption option;
  final AppColorTheme colorTheme;
  final VoidCallback? onSelected;

  const LoanOptionCard({
    super.key,
    required this.option,
    required this.colorTheme,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      color: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorTheme.dark, width: 1.5),
      ),
      child: InkWell(
        onTap: onSelected,
        hoverColor: colorTheme.light,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._buildTerms(),
                    const SizedBox(height: 12),
                    _buildItemsList(),
                    // Pushes the button to the bottom on shorter cards.
                    const Spacer(),
                    const SizedBox(height: 16),
                    _buildSelectButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: colorTheme.light,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          Text(
            option.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorTheme.dark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            option.isNoLoan
                ? 'No debt'
                : '${option.principal.toStringAsFixed(0)} principal',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTerms() {
    if (option.isNoLoan) {
      return [
        _buildTermRow(Icons.block_rounded, 'No loan payments'),
        _buildTermRow(Icons.inventory_2_outlined, 'No starting items'),
      ];
    }

    return [
      _buildTermRow(
        Icons.calendar_month_outlined,
        '${option.durationWeeks} weekly payments',
      ),
      _buildTermRow(
        option.fixedRate ? Icons.lock_outline_rounded : Icons.trending_up,
        option.fixedRate ? 'Fixed interest rate' : 'Variable interest rate',
      ),
    ];
  }

  Widget _buildTermRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colorTheme.dark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList() {
    if (option.startingItems.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'STARTING ITEMS',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        for (final item in option.startingItems)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${item.quantity}×  ${item.displayName}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSelectButton() {
    return FilledButton(
      onPressed: onSelected,
      style: FilledButton.styleFrom(
        backgroundColor: colorTheme.dark,
        foregroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(option.isNoLoan ? 'Play Without a Loan' : 'Choose This Loan'),
    );
  }
}
