import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Which citizens the table shows.
enum CitizenFilter {
  all('All'),
  players('Players'),
  ai('AI citizens'),
  hasLoans('Has loans'),
  missedPayments('Missed payments');

  final String label;

  const CitizenFilter(this.label);

  bool matches(ColonyCitizen citizen) {
    return switch (this) {
      CitizenFilter.all => true,
      CitizenFilter.players => !citizen.player.ai,
      CitizenFilter.ai => citizen.player.ai,
      CitizenFilter.hasLoans => citizen.activeLoans.isNotEmpty,
      CitizenFilter.missedPayments => citizen.isBehindOnPayments,
    };
  }
}

/// Name search, filter chips and a refresh button above the citizens table.
class CitizenFilterBar extends StatelessWidget {
  final CitizenFilter selectedFilter;
  final ValueChanged<CitizenFilter> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;

  const CitizenFilterBar({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onRefresh,
  });

  static const double _searchWidth = 260;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: _searchWidth,
          child: TextField(
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search citizens',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceWhite,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
        for (final filter in CitizenFilter.values)
          ChoiceChip(
            label: Text(filter.label),
            selected: filter == selectedFilter,
            onSelected: (_) => onFilterChanged(filter),
            selectedColor: AppColors.diamondBlueLight,
            backgroundColor: AppColors.surfaceWhite,
            side: BorderSide(
              color:
                  filter == selectedFilter
                      ? AppColors.diamondBlueDark
                      : AppColors.border,
            ),
            labelStyle: TextStyle(
              color:
                  filter == selectedFilter
                      ? AppColors.diamondBlueDark
                      : AppColors.textPrimary,
            ),
          ),
        IconButton(
          onPressed: onRefresh,
          tooltip: 'Refresh citizens',
          icon: const Icon(Icons.refresh, color: AppColors.diamondBlueDark),
        ),
      ],
    );
  }
}
