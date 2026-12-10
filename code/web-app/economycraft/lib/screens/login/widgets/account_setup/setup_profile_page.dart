import 'package:economycraft/screens/login/widgets/account_setup/avatar_upload_field.dart';
import 'package:economycraft/screens/login/widgets/account_setup/minecraft_username_selector.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_page_card.dart';
import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Page 3: link a Minecraft username, optional avatar and notifications.
class SetupProfilePage extends StatefulWidget {
  final String stepLabel;
  final Future<List<String>?> Function() loadPlayerNames;
  final Future<String?> Function() uploadAvatar;

  /// Saves the profile. The parent advances to the next page on success.
  final Future<void> Function(String username, bool notificationsEnabled)
  onContinue;

  const SetupProfilePage({
    super.key,
    required this.stepLabel,
    required this.loadPlayerNames,
    required this.uploadAvatar,
    required this.onContinue,
  });

  @override
  State<SetupProfilePage> createState() => _SetupProfilePageState();
}

class _SetupProfilePageState extends State<SetupProfilePage> {
  String? _selectedUsername;
  bool _notificationsEnabled = false;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return SetupPageCard(
      stepLabel: widget.stepLabel,
      title: 'Your Player Profile',
      subtitle: 'Link your Minecraft account and personalize your profile.',
      maxWidth: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLabel('Minecraft Username'),
          MinecraftUsernameSelector(
            loadPlayerNames: widget.loadPlayerNames,
            enabled: !_isSubmitting,
            onSelected: _handleUsernameSelected,
          ),
          const SizedBox(height: 20),
          _buildLabel('Profile Picture'),
          AvatarUploadField(
            label: 'Player Avatar',
            enabled: !_isSubmitting,
            onUpload: widget.uploadAvatar,
          ),
          const SizedBox(height: 20),
          _buildLabel('Notifications'),
          _buildNotificationsSwitch(),
          const SizedBox(height: 24),
          AuthPrimaryButton(
            label: 'Continue',
            isLoading: _isSubmitting,
            onPressed: _selectedUsername == null ? null : _handleContinue,
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildNotificationsSwitch() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: SwitchListTile(
        value: _notificationsEnabled,
        onChanged: _isSubmitting ? null : _handleNotificationsChanged,
        activeTrackColor: AppColors.emeraldGreenDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Enable notifications',
          style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
        ),
        subtitle: const Text(
          'Get alerts about loans, orders and market activity.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  void _handleUsernameSelected(String? username) {
    setState(() {
      _selectedUsername = username;
    });
  }

  void _handleNotificationsChanged(bool isEnabled) {
    setState(() {
      _notificationsEnabled = isEnabled;
    });
  }

  Future<void> _handleContinue() async {
    final username = _selectedUsername;
    if (username == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });

    await widget.onContinue(username, _notificationsEnabled);

    // On success the parent swaps pages and this widget is unmounted.
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
  }
}
