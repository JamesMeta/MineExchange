import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/screens/player_profile/widgets/profile_details_card.dart';
import 'package:economycraft/screens/player_profile/widgets/profile_header_card.dart';
import 'package:economycraft/screens/player_profile/widgets/profile_settings_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The signed-in player's profile: avatar and balance, account details and
/// the account settings they can toggle.
class PlayerProfileScreen extends StatefulWidget {
  const PlayerProfileScreen({super.key});

  @override
  State<PlayerProfileScreen> createState() => _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends State<PlayerProfileScreen> {
  static const double _maxContentWidth = 1250;
  static const double _wideLayoutBreakpoint = 950;

  late Future<Map<String, dynamic>> _userDataFuture;

  @override
  void initState() {
    super.initState();
    _userDataFuture = _fetchUserData();
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreenWidget(
      appBarTitle: const Text(
        'Player Profile',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _userDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator();
          }
          final userData = snapshot.data;
          if (snapshot.hasError || userData == null || userData.isEmpty) {
            return _buildLoadError();
          }
          return _buildProfile(userData);
        },
      ),
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  Widget _buildProfile(Map<String, dynamic> userData) {
    final headerCard = ProfileHeaderCard(
      username: userData['minecraft_username']?.toString() ?? 'Player',
      initialAvatarUrl: userData['avatar_url']?.toString() ?? '',
      balance: (userData['money'] as num?)?.toDouble() ?? 0.0,
      onChangeAvatar: _uploadAvatar,
    );
    final detailsCard = ProfileDetailsCard(
      email: userData['email']?.toString() ?? '',
      linkedColony: _linkedColonyFrom(userData),
      createdAt: DateTime.tryParse(userData['created_at']?.toString() ?? ''),
      userRowId: userData['id'] as int?,
    );
    final settingsCard = ProfileSettingsCard(
      notificationsEnabled: userData['notifications_enabled'] == true,
      automaticOrderFulfillment:
          userData['automatic_order_fulfillment'] == true,
      onNotificationsChanged: _saveNotificationsEnabled,
      onAutomaticFulfillmentChanged: _saveAutomaticOrderFulfillment,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
              final detailColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  detailsCard,
                  const SizedBox(height: 20),
                  settingsCard,
                ],
              );

              if (!isWide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    headerCard,
                    const SizedBox(height: 20),
                    detailColumn,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: headerCard),
                  const SizedBox(width: 20),
                  Expanded(flex: 3, child: detailColumn),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLoadError() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline,
          size: 50,
          color: AppColors.errorRedDark,
        ),
        const SizedBox(height: 15),
        const Text(
          'Could not load your profile.',
          style: TextStyle(fontSize: 20, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 15),
        FilledButton.icon(
          onPressed: _retry,
          icon: const Icon(Icons.refresh, size: 22),
          label: const Text('Try again'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.diamondBlueDark,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _fetchUserData() {
    return SupabaseHelper.player.getUserData();
  }

  void _retry() {
    setState(() {
      _userDataFuture = _fetchUserData();
    });
  }

  Company? _linkedColonyFrom(Map<String, dynamic> userData) {
    final colonyRow = userData['linked_colony_details'];
    return colonyRow is Map<String, dynamic>
        ? Company.fromMap(colonyRow)
        : null;
  }

  Future<PictureUploadResult> _uploadAvatar() {
    return SupabaseHelper.storage.updateUserProfilePicture();
  }

  Future<bool?> _saveNotificationsEnabled(bool newValue) {
    return SupabaseHelper.login.setNotificationsEnabled(newValue);
  }

  Future<bool?> _saveAutomaticOrderFulfillment(bool newValue) {
    return SupabaseHelper.player.updateAutomaticOrderFulfillment(newValue);
  }
}
