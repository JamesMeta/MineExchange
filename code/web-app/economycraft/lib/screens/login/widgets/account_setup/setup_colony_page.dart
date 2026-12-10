import 'package:economycraft/screens/login/widgets/account_setup/avatar_upload_field.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_page_card.dart';
import 'package:economycraft/screens/login/widgets/auth_input_decoration.dart';
import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Page 4: create the player's colony (stored as a company) on MineExchange.
class SetupColonyPage extends StatefulWidget {
  final String stepLabel;
  final String description;
  final Future<String?> Function() uploadAvatar;

  /// Creates the colony. The parent advances to the next page on success.
  final Future<void> Function(String colonyName, String avatarUrl) onContinue;

  const SetupColonyPage({
    super.key,
    required this.stepLabel,
    required this.description,
    required this.uploadAvatar,
    required this.onContinue,
  });

  static const int maxColonyNameLength = 32;

  @override
  State<SetupColonyPage> createState() => _SetupColonyPageState();
}

class _SetupColonyPageState extends State<SetupColonyPage> {
  final TextEditingController _nameController = TextEditingController();
  String _avatarUrl = '';
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return SetupPageCard(
      stepLabel: widget.stepLabel,
      title: 'Found Your Colony',
      subtitle: 'Your colony is how you trade on MineExchange.',
      maxWidth: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          _buildNameField(),
          const SizedBox(height: 12),
          _buildInGameNameWarning(),
          const SizedBox(height: 20),
          AvatarUploadField(
            label: 'Colony Avatar',
            placeholderIcon: Icons.castle_outlined,
            enabled: !_isSubmitting,
            onUpload: widget.uploadAvatar,
            onUploaded: _handleAvatarUploaded,
          ),
          const SizedBox(height: 24),
          _buildContinueButton(),
        ],
      ),
    );
  }

  Widget _buildNameField() {
    return TextField(
      controller: _nameController,
      enabled: !_isSubmitting,
      maxLength: SetupColonyPage.maxColonyNameLength,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _handleContinue(),
      decoration: buildAuthInputDecoration(
        labelText: 'Colony Name',
        prefixIcon: Icons.flag_outlined,
      ),
    );
  }

  Widget _buildInGameNameWarning() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.diamondBlueLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.diamondBlueDark.withValues(alpha: 0.3),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.priority_high_rounded,
            size: 18,
            color: AppColors.diamondBlueDark,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Important: you must use this exact same colony name when you '
              'create your colony in game, or the two will not be linked.',
              style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  /// Rebuilds only the button as the user types.
  Widget _buildContinueButton() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _nameController,
      builder: (context, value, _) {
        final hasName = value.text.trim().isNotEmpty;
        return AuthPrimaryButton(
          label: 'Create Colony',
          isLoading: _isSubmitting,
          onPressed: hasName ? _handleContinue : null,
        );
      },
    );
  }

  void _handleAvatarUploaded(String url) {
    _avatarUrl = url;
  }

  Future<void> _handleContinue() async {
    final colonyName = _nameController.text.trim();
    if (colonyName.isEmpty || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });

    await widget.onContinue(colonyName, _avatarUrl);

    // On success the parent swaps pages and this widget is unmounted.
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
