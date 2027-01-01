import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/common_widgets/form_skeleton.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/colony_picker_grid.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_link.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/rate_percent_input.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The colony a tariff is placed on.
typedef TariffTarget = ({int id, String name, String avatarUrl});

/// Places a new tariff on a colony, or changes the rate of an existing one.
///
/// With no [fixedTarget], the owner picks the colony from [loadColonies],
/// minus [excludedColonyIds] (their own colony and those they already
/// tariff). Pops `true` once saved, or nothing if cancelled.
class TariffEditorDialog extends StatefulWidget {
  /// The colony being tariffed, when it is already decided: editing a
  /// tariff, or retaliating against one.
  final TariffTarget? fixedTarget;

  /// The tariff being edited, or null when placing a new one.
  final Tariff? existingTariff;

  /// Resolves to null if the colonies could not be loaded.
  final Future<List<Company>?> Function() loadColonies;
  final Set<int> excludedColonyIds;

  /// Saves [rate] on [target]. Resolves to false if it failed.
  final Future<bool> Function(TariffTarget target, double rate) onSave;

  const TariffEditorDialog({
    super.key,
    this.fixedTarget,
    this.existingTariff,
    required this.loadColonies,
    required this.excludedColonyIds,
    required this.onSave,
  });

  @override
  State<TariffEditorDialog> createState() => _TariffEditorDialogState();
}

class _TariffEditorDialogState extends State<TariffEditorDialog> {
  static const double _defaultRate = 0.10;
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );

  late Future<List<Company>?>? _coloniesFuture;
  TariffTarget? _target;
  late double _rate;
  bool _isSaving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _target = widget.fixedTarget;
    _rate = widget.existingTariff?.rate ?? _defaultRate;
    _coloniesFuture = widget.fixedTarget == null ? widget.loadColonies() : null;
  }

  bool get _isEditing => widget.existingTariff != null;

  bool get _canSave {
    if (_target == null || _isSaving) return false;
    final existingRate = widget.existingTariff?.rate;
    return existingRate == null || (existingRate - _rate).abs() > 1e-9;
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final target = _target;
    if (target == null) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    final saved = await widget.onSave(target, _rate);
    if (!mounted) return;

    if (saved) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _isSaving = false;
      _saveError = 'The tariff could not be saved. Please try again.';
    });
  }

  void _retryColonies() {
    setState(() {
      _coloniesFuture = widget.loadColonies();
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Stay open until the request finishes, so its result is shown.
      canPop: !_isSaving,
      child: AlertDialog(
        // The colony grid makes the dialog tall; scroll on short windows.
        scrollable: true,
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(_isEditing ? 'Change tariff' : 'Place a tariff'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'A tariff raises the price of that colony\'s goods when your '
                'citizens buy them.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const PolicyHelpLink(
                topic: PolicyHelpTopic.tariffs,
                label: 'When should I use a tariff?',
              ),
              const SizedBox(height: 16),
              _buildLabel('Colony'),
              const SizedBox(height: 6),
              widget.fixedTarget == null
                  ? _buildColonyPicker()
                  : _buildTargetSummary(widget.fixedTarget!),
              const SizedBox(height: 20),
              _buildLabel('Tariff rate'),
              const SizedBox(height: 6),
              RatePercentInput(
                value: _rate,
                min: Tariff.minRate,
                max: Tariff.maxRate,
                colorTheme: AppColorThemes.warning,
                enabled: !_isSaving,
                onChanged: (rate) => setState(() => _rate = rate),
              ),
              if (_isEditing) ...[
                const SizedBox(height: 6),
                Text(
                  'Currently ${_percentFormat.format(widget.existingTariff!.rate)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _saveError!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.errorRedDark,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _canSave ? _save : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warningAmberDark,
              foregroundColor: Colors.white,
            ),
            child:
                _isSaving
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : Text(_isEditing ? 'Save' : 'Place tariff'),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildTargetSummary(TariffTarget target) {
    return Row(
      children: [
        MarketProductAvatar(
          imageUrl: target.avatarUrl,
          backgroundColor: AppColors.surfaceLight,
          size: 40,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            target.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  /// The colonies the owner can tariff, as a searchable avatar grid, with
  /// the current pick shown above it so it stays visible while searching.
  Widget _buildColonyPicker() {
    const noColonies = Text(
      'There are no other colonies to place a tariff on.',
      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
    );

    return FutureContent<List<Company>>(
      future: _coloniesFuture!,
      // The picker's search box and grid.
      skeleton: const FormSkeleton(blockHeights: [40, 280]),
      error: LoadErrorMessage(
        message: 'Could not load the other colonies.',
        onRetry: _retryColonies,
      ),
      builder: (context, allColonies) {
        final colonies =
            allColonies
                .where((c) => !widget.excludedColonyIds.contains(c.id))
                .toList()
              ..sort((a, b) => a.name.compareTo(b.name));
        if (colonies.isEmpty) return noColonies;

        final target = _target;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (target != null) ...[
              _buildTargetSummary(target),
              const SizedBox(height: 10),
            ],
            ColonyPickerGrid(
              colonies: colonies,
              selectedColonyId: target?.id,
              enabled: !_isSaving,
              onSelected:
                  (colony) => setState(() {
                    _target = (
                      id: colony.id,
                      name: colony.name,
                      avatarUrl: colony.avatarUrl,
                    );
                  }),
            ),
          ],
        );
      },
    );
  }
}
