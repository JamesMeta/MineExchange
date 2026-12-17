import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Switches the orders screen between orders the player bought and orders
/// the player has to sell.
class OrderRoleSwitch extends StatelessWidget {
  final OrderRole selectedRole;
  final ValueChanged<OrderRole> onChanged;

  const OrderRoleSwitch({
    super.key,
    required this.selectedRole,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Stretches across the panel so the two sides read as large tabs.
    return SizedBox(
      width: double.infinity,
      child: _buildSegmentedButton(context),
    );
  }

  Widget _buildSegmentedButton(BuildContext context) {
    // Purchases use diamond blue and sales emerald green, matching the home
    // screen order cards.
    final selectedTheme =
        selectedRole == OrderRole.buyer
            ? AppColorThemes.diamond
            : AppColorThemes.emerald;
    // Start from the theme's label style so the app's Minecraft font is kept.
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold);

    return SegmentedButton<OrderRole>(
      segments: const [
        ButtonSegment(
          value: OrderRole.buyer,
          icon: Icon(Icons.shopping_bag),
          label: Text('Purchases'),
        ),
        ButtonSegment(
          value: OrderRole.seller,
          icon: Icon(Icons.local_shipping),
          label: Text('Sales'),
        ),
      ],
      selected: {selectedRole},
      showSelectedIcon: false,
      onSelectionChanged: (selection) => onChanged(selection.first),
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.textSecondary,
        selectedBackgroundColor: selectedTheme.soft,
        selectedForegroundColor: selectedTheme.dark,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        iconSize: 26,
        textStyle: labelStyle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
