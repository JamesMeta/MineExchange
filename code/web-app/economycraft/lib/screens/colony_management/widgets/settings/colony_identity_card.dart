import 'package:economycraft/classes/colony_rename_result.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:economycraft/common_widgets/build_edit_dialog_widget.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The colony's avatar and name, with buttons to change each.
class ColonyIdentityCard extends StatefulWidget {
  final Company colony;

  final Future<ColonyRenameResult> Function(String newName) onRename;

  /// Lets the player pick a new avatar, then uploads and saves it.
  final Future<PictureUploadResult> Function() onChangeAvatar;

  const ColonyIdentityCard({
    super.key,
    required this.colony,
    required this.onRename,
    required this.onChangeAvatar,
  });

  @override
  State<ColonyIdentityCard> createState() => _ColonyIdentityCardState();
}

class _ColonyIdentityCardState extends State<ColonyIdentityCard>
    with SnackbarService {
  static const double _avatarSize = 160;

  bool _isRenaming = false;
  bool _isUploading = false;

  Future<void> _openRenameDialog() async {
    await showDialog<void>(
      context: context,
      builder:
          (_) => BuildEditDialogWidget(
            title: 'Rename colony',
            initialValue: widget.colony.name,
            onSave: _rename,
          ),
    );
  }

  Future<void> _rename(String rawName) async {
    final newName = rawName.trim();
    if (newName.isEmpty) {
      showErrorSnackbar(context, 'Colony name cannot be empty.');
      return;
    }
    if (newName == widget.colony.name) return;

    setState(() => _isRenaming = true);
    final result = await widget.onRename(newName);
    if (!mounted) return;

    setState(() => _isRenaming = false);
    switch (result) {
      case ColonyRenameResult.renamed:
        showSuccessSnackbar(context, 'Colony renamed to $newName.');
      case ColonyRenameResult.nameTaken:
        showErrorSnackbar(context, 'The name $newName is already taken.');
      case ColonyRenameResult.failed:
        showErrorSnackbar(
          context,
          'Could not rename the colony. Please try again.',
        );
    }
  }

  Future<void> _changeAvatar() async {
    setState(() => _isUploading = true);
    final upload = await widget.onChangeAvatar();
    if (!mounted) return;

    setState(() => _isUploading = false);
    switch (upload.status) {
      case PictureUploadStatus.uploaded:
        showSuccessSnackbar(context, 'Colony avatar updated!');
      case PictureUploadStatus.cancelled:
        break;
      case PictureUploadStatus.failed:
        showErrorSnackbar(context, 'Could not update the colony avatar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Identity',
      icon: Icons.badge_outlined,
      child: Column(
        children: [
          _buildAvatar(),
          const SizedBox(height: 12),
          _buildActionButton(
            label: 'Change avatar',
            icon: Icons.photo_camera_outlined,
            isBusy: _isUploading,
            onPressed: _changeAvatar,
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.divider),
          const SizedBox(height: 12),
          _buildNameRow(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final fallback = Container(
      width: _avatarSize,
      height: _avatarSize,
      color: AppColors.diamondBlueLight,
      child: const Icon(
        Icons.location_city,
        size: 72,
        color: AppColors.diamondBlueDark,
      ),
    );
    final avatarUrl = widget.colony.avatarUrl;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.diamondBlue, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child:
            avatarUrl.isEmpty
                ? fallback
                : Image.network(
                  avatarUrl,
                  width: _avatarSize,
                  height: _avatarSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }

  Widget _buildNameRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Colony name',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                widget.colony.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _buildActionButton(
          label: 'Rename',
          icon: Icons.edit_outlined,
          isBusy: _isRenaming,
          onPressed: _openRenameDialog,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required bool isBusy,
    required VoidCallback onPressed,
  }) {
    return FilledButton.icon(
      onPressed: isBusy ? null : onPressed,
      icon:
          isBusy
              ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
              : Icon(icon, size: 20),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.diamondBlueDark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
