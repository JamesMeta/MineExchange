import 'package:economycraft/screens/home/widgets/dashboard_card.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Welcome block showing the player's avatar, Minecraft username and balance.
class PlayerSummaryCard extends StatelessWidget {
  final Future<Map<String, dynamic>?> userDataFuture;
  final VoidCallback onViewProfile;

  const PlayerSummaryCard({
    super.key,
    required this.userDataFuture,
    required this.onViewProfile,
  });

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Welcome back',
      icon: Icons.person,
      actionLabel: 'Profile',
      onActionPressed: onViewProfile,
      child: FutureBuilder<Map<String, dynamic>?>(
        future: userDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const DashboardLoadingPlaceholder(height: 72);
          }
          final userData = snapshot.data;
          if (snapshot.hasError || userData == null || userData.isEmpty) {
            return const DashboardEmptyState.error(
              message: 'Could not load your player data.',
            );
          }
          return _buildContent(userData);
        },
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> userData) {
    final username = userData['minecraft_username']?.toString() ?? 'Player';
    final avatarUrl = userData['avatar_url']?.toString() ?? '';
    final money = (userData['money'] as num?)?.toDouble() ?? 0.0;

    return Row(
      children: [
        _buildAvatar(avatarUrl),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                username,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              const Text(
                'Wallet balance',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                _currencyFormat.format(money),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color:
                      money < 0
                          ? AppColors.errorRedDark
                          : AppColors.emeraldGreenDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(String avatarUrl) {
    const size = 72.0;
    final fallback = Container(
      width: size,
      height: size,
      color: AppColors.diamondBlueLight,
      child: const Icon(
        Icons.person,
        size: 40,
        color: AppColors.diamondBlueDark,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.diamondBlue, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child:
            avatarUrl.isEmpty
                ? fallback
                : Image.network(
                  avatarUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }
}
