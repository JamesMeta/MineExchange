import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Optional avatar picker that shows a preview of the uploaded image.
///
/// [onUpload] opens the file picker and uploads the image, returning its
/// public URL (null or empty when cancelled or failed).
class AvatarUploadField extends StatefulWidget {
  final String label;
  final IconData placeholderIcon;
  final Future<String?> Function() onUpload;
  final ValueChanged<String>? onUploaded;
  final bool enabled;

  const AvatarUploadField({
    super.key,
    required this.label,
    required this.onUpload,
    this.placeholderIcon = Icons.person_outline_rounded,
    this.onUploaded,
    this.enabled = true,
  });

  @override
  State<AvatarUploadField> createState() => _AvatarUploadFieldState();
}

class _AvatarUploadFieldState extends State<AvatarUploadField>
    with SnackbarService {
  String? _avatarUrl;
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildPreview(),
          const SizedBox(width: 16),
          Expanded(child: _buildDetails()),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    final hasAvatar = _avatarUrl != null;
    return CircleAvatar(
      radius: 32,
      backgroundColor: AppColors.diamondBlueLight,
      foregroundImage: hasAvatar ? NetworkImage(_avatarUrl!) : null,
      child: Icon(
        widget.placeholderIcon,
        size: 30,
        color: AppColors.diamondBlueDark,
      ),
    );
  }

  Widget _buildDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Optional. You can change this later.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: widget.enabled && !_isUploading ? _handleUpload : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.diamondBlueDark,
            side: const BorderSide(color: AppColors.diamondBlueDark),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon:
              _isUploading
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.upload_rounded, size: 18),
          label: Text(_avatarUrl == null ? 'Upload Image' : 'Replace Image'),
        ),
      ],
    );
  }

  Future<void> _handleUpload() async {
    setState(() {
      _isUploading = true;
    });

    final url = await widget.onUpload();

    if (!mounted) return;
    setState(() {
      _isUploading = false;
    });

    if (url == null || url.isEmpty) {
      showWarningSnackbar(context, 'No image was uploaded.');
      return;
    }

    setState(() {
      _avatarUrl = url;
    });
    widget.onUploaded?.call(url);
  }
}
