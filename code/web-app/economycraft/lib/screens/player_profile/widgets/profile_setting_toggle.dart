import 'dart:async';

import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// One on/off account setting with a title, description and switch.
///
/// Flips immediately when tapped and saves in the background; if the save
/// fails the switch flips back and the player is told.
class ProfileSettingToggle extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool initialValue;

  /// Saves the new value and returns true if it was stored.
  final Future<bool?> Function(bool newValue) onSave;

  const ProfileSettingToggle({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.initialValue,
    required this.onSave,
  });

  @override
  State<ProfileSettingToggle> createState() => _ProfileSettingToggleState();
}

class _ProfileSettingToggleState extends State<ProfileSettingToggle>
    with SnackbarService {
  late bool _isEnabled;

  @override
  void initState() {
    super.initState();
    _isEnabled = widget.initialValue;
  }

  void _onChanged(bool newValue) {
    setState(() => _isEnabled = newValue);
    unawaited(_save(newValue));
  }

  Future<void> _save(bool newValue) async {
    bool? saved;
    try {
      saved = await widget.onSave(newValue);
    } catch (_) {
      saved = false;
    }
    if (saved == true || !mounted) return;

    setState(() => _isEnabled = !newValue);
    showErrorSnackbar(
      context,
      'Could not update ${widget.title.toLowerCase()}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _isEnabled ? AppColorThemes.emerald : AppColorThemes.diamond;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.light,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(widget.icon, size: 25, color: theme.dark),
          ),
          const SizedBox(width: 15),
          Expanded(child: _buildLabels()),
          const SizedBox(width: 15),
          Transform.scale(
            scale: 1.25,
            child: Switch(
              value: _isEnabled,
              activeTrackColor: AppColors.emeraldGreen,
              onChanged: _onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabels() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          widget.description,
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
