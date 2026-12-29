import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A searchable grid of colonies shown by avatar and name, so an owner can
/// pick one by its picture as well as by typing.
class ColonyPickerGrid extends StatefulWidget {
  static const double _gridHeight = 280;

  final List<Company> colonies;
  final int? selectedColonyId;
  final ValueChanged<Company> onSelected;
  final bool enabled;

  const ColonyPickerGrid({
    super.key,
    required this.colonies,
    required this.selectedColonyId,
    required this.onSelected,
    this.enabled = true,
  });

  @override
  State<ColonyPickerGrid> createState() => _ColonyPickerGridState();
}

class _ColonyPickerGridState extends State<ColonyPickerGrid> {
  String _query = '';

  List<Company> get _visibleColonies {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.colonies;
    return widget.colonies
        .where((colony) => colony.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colonies = _visibleColonies;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          enabled: widget.enabled,
          onChanged: (query) => setState(() => _query = query),
          decoration: InputDecoration(
            hintText: 'Search colonies',
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          height: ColonyPickerGrid._gridHeight,
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child:
              colonies.isEmpty
                  ? const Center(
                    child: Text(
                      'No colonies match your search.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                  : GridView.builder(
                    padding: const EdgeInsets.all(10),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 110,
                          mainAxisExtent: 112,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: colonies.length,
                    itemBuilder:
                        (context, index) => _buildColonyTile(colonies[index]),
                  ),
        ),
      ],
    );
  }

  Widget _buildColonyTile(Company colony) {
    final isSelected = colony.id == widget.selectedColonyId;

    return Tooltip(
      message: colony.name,
      waitDuration: const Duration(milliseconds: 600),
      child: Material(
        color:
            isSelected ? AppColors.warningAmberLight : AppColors.surfaceWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isSelected ? AppColors.warningAmberDark : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: widget.enabled ? () => widget.onSelected(colony) : null,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    MarketProductAvatar(
                      showLoadingSpinner: false,
                      imageUrl: colony.avatarUrl,
                      backgroundColor: AppColors.surfaceLight,
                      size: 56,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      colony.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Positioned(
                  top: 4,
                  right: 4,
                  child: Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.warningAmberDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
