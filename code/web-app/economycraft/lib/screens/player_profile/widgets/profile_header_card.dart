import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Player avatar, Minecraft username, wallet balance and the button to change
/// the avatar. Owns the avatar URL so a new upload only rebuilds this card.
class ProfileHeaderCard extends StatefulWidget {
  final String username;
  final String initialAvatarUrl;
  final double balance;

  /// Lets the player pick a new avatar, then uploads and saves it.
  final Future<PictureUploadResult> Function() onChangeAvatar;

  const ProfileHeaderCard({
    super.key,
    required this.username,
    required this.initialAvatarUrl,
    required this.balance,
    required this.onChangeAvatar,
  });

  @override
  State<ProfileHeaderCard> createState() => _ProfileHeaderCardState();
}

class _ProfileHeaderCardState extends State<ProfileHeaderCard>
    with SnackbarService {
  static const double _avatarSize = 175;
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  late String _avatarUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _avatarUrl = widget.initialAvatarUrl;
  }

  Future<void> _changeAvatar() async {
    setState(() => _isUploading = true);
    final upload = await widget.onChangeAvatar();
    if (!mounted) return;

    setState(() {
      _isUploading = false;
      _avatarUrl = upload.url ?? _avatarUrl;
    });

    switch (upload.status) {
      case PictureUploadStatus.uploaded:
        showSuccessSnackbar(context, 'Avatar updated!');
      case PictureUploadStatus.cancelled:
        break;
      case PictureUploadStatus.failed:
        showErrorSnackbar(context, 'Could not update your avatar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Player',
      scale: 1.25,
      icon: Icons.person,
      child: Column(
        children: [
          _buildAvatar(),
          const SizedBox(height: 20),
          Text(
            widget.username,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 15),
          _buildBalance(),
          const SizedBox(height: 25),
          _buildChangeAvatarButton(),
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
        Icons.person,
        size: 80,
        color: AppColors.diamondBlueDark,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.diamondBlue, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child:
            _avatarUrl.isEmpty
                ? fallback
                : Image.network(
                  _avatarUrl,
                  width: _avatarSize,
                  height: _avatarSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }

  Widget _buildBalance() {
    final isNegative = widget.balance < 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
      decoration: BoxDecoration(
        color:
            isNegative ? AppColors.errorRedLight : AppColorThemes.emerald.light,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Text(
            'Wallet balance',
            style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 3),
          Text(
            _currencyFormat.format(widget.balance),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color:
                  isNegative
                      ? AppColors.errorRedDark
                      : AppColors.emeraldGreenDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChangeAvatarButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _isUploading ? null : _changeAvatar,
        icon:
            _isUploading
                ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                : const Icon(Icons.photo_camera_outlined, size: 22),
        label: const Text('Change avatar'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.diamondBlueDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          textStyle: const TextStyle(fontSize: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
