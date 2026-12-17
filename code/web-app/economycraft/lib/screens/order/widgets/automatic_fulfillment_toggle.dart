import 'dart:async';

import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Shows whether automatic order fulfillment is enabled and lets the player
/// turn it on or off. Owns its own state so toggling it never rebuilds the
/// order list.
class AutomaticFulfillmentToggle extends StatefulWidget {
  /// Returns the current setting, or null if it could not be loaded.
  final Future<bool?> Function() loadEnabled;

  /// Saves the new setting and returns true if it was stored.
  final Future<bool?> Function(bool newValue) saveEnabled;

  const AutomaticFulfillmentToggle({
    super.key,
    required this.loadEnabled,
    required this.saveEnabled,
  });

  @override
  State<AutomaticFulfillmentToggle> createState() =>
      _AutomaticFulfillmentToggleState();
}

class _AutomaticFulfillmentToggleState extends State<AutomaticFulfillmentToggle>
    with SnackbarService {
  bool? _isEnabled;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSetting();
  }

  Future<void> _loadSetting() async {
    final isEnabled = await widget.loadEnabled();
    if (!mounted) return;
    setState(() {
      _isEnabled = isEnabled;
      _isLoading = false;
    });
  }

  /// Flips the switch immediately and saves in the background.
  void _onChanged(bool newValue) {
    setState(() => _isEnabled = newValue);
    unawaited(_saveSetting(newValue));
  }

  /// Saves the setting; on failure the switch flips back to its previous
  /// position and the player is told the change was not stored.
  Future<void> _saveSetting(bool newValue) async {
    bool? saved;
    try {
      saved = await widget.saveEnabled(newValue);
    } catch (_) {
      saved = false;
    }
    if (saved == true || !mounted) return;

    setState(() => _isEnabled = !newValue);
    showErrorSnackbar(context, 'Could not update automatic fulfillment.');
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = _isEnabled == true;
    final theme = isEnabled ? AppColorThemes.emerald : AppColorThemes.warning;

    // Sized to fit inside the 56px app bar.
    return Tooltip(
      message:
          'When on, your orders are completed automatically whenever you '
          'have the items or cash needed.',
      child: _buildPill(theme, isEnabled),
    );
  }

  Widget _buildPill(AppColorTheme theme, bool isEnabled) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 4, 3),
      decoration: BoxDecoration(
        color: theme.light,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt, color: theme.dark, size: 20),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Automatic fulfillment',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                _statusText(),
                style: TextStyle(fontSize: 11, color: theme.dark),
              ),
            ],
          ),
          const SizedBox(width: 8),
          _buildSwitch(isEnabled),
        ],
      ),
    );
  }

  String _statusText() {
    if (_isLoading) return 'Loading...';
    if (_isEnabled == null) return 'Could not load setting';
    return _isEnabled! ? 'On' : 'Off: complete orders manually';
  }

  Widget _buildSwitch(bool isEnabled) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Switch(
      value: isEnabled,
      activeTrackColor: AppColors.emeraldGreen,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onChanged: _isEnabled == null ? null : _onChanged,
    );
  }
}
