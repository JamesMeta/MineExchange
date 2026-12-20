import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/player_profile/widgets/profile_setting_toggle.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Account settings the player can switch on or off.
class ProfileSettingsCard extends StatelessWidget {
  final bool notificationsEnabled;
  final bool automaticOrderFulfillment;
  final Future<bool?> Function(bool newValue) onNotificationsChanged;
  final Future<bool?> Function(bool newValue) onAutomaticFulfillmentChanged;

  const ProfileSettingsCard({
    super.key,
    required this.notificationsEnabled,
    required this.automaticOrderFulfillment,
    required this.onNotificationsChanged,
    required this.onAutomaticFulfillmentChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Settings',
      scale: 1.25,
      icon: Icons.tune,
      colorTheme: AppColorThemes.emerald,
      child: Column(
        children: [
          ProfileSettingToggle(
            title: 'Notifications',
            description: 'Get alerts about loans, orders and market activity.',
            icon: Icons.notifications_outlined,
            initialValue: notificationsEnabled,
            onSave: onNotificationsChanged,
          ),
          const Divider(height: 1, color: AppColors.divider),
          ProfileSettingToggle(
            title: 'Automatic order fulfillment',
            description:
                'Complete your orders automatically whenever you have the '
                'items or cash needed.',
            icon: Icons.bolt,
            initialValue: automaticOrderFulfillment,
            onSave: onAutomaticFulfillmentChanged,
          ),
        ],
      ),
    );
  }
}
