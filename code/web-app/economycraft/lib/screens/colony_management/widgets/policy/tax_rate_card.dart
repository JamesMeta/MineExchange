import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/rate_percent_input.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The colony's sales tax: the current rate, an editor for a new one and an
/// estimate of what it would bring in.
///
/// Tax is added to the buyer's price on every sale by the colony's citizens.
class TaxRateCard extends StatefulWidget {
  static const double minRate = 0;
  static const double maxRate = 1;

  /// Above this, the card warns that taxes may be slowing trade.
  static const double highRateWarning = 0.25;

  final double currentRate;

  /// Goods sold by the colony's citizens over the last 7 days.
  final double gdp7d;

  /// What the tax actually brought in, as filled in by the cron.
  final double taxIncomeDaily;

  /// Saves [rate] as the colony's tax rate. Resolves to false if it failed.
  final Future<bool> Function(double rate) onSave;

  const TaxRateCard({
    super.key,
    required this.currentRate,
    required this.gdp7d,
    required this.taxIncomeDaily,
    required this.onSave,
  });

  @override
  State<TaxRateCard> createState() => _TaxRateCardState();
}

class _TaxRateCardState extends State<TaxRateCard> with SnackbarService {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _percentFormat = NumberFormat.decimalPercentPattern(
    decimalDigits: 1,
  );

  late double _draftRate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _draftRate = widget.currentRate;
  }

  /// After a save the parent passes the new rate down; keep the draft in step
  /// unless the owner has started another edit.
  @override
  void didUpdateWidget(covariant TaxRateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentRate != widget.currentRate &&
        _draftRate == oldWidget.currentRate) {
      _draftRate = widget.currentRate;
    }
  }

  // ── Figures ────────────────────────────────────────────────────────────────

  bool get _hasChanges => (_draftRate - widget.currentRate).abs() > 1e-9;

  /// Average daily sales over the last week, which tax is charged on.
  double get _dailySales => widget.gdp7d / 7;

  double _estimatedRevenue(double rate) => _dailySales * rate;

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _confirmAndSave() async {
    final newRate = _draftRate;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (_) => ConfirmationDialogWidget(
            title: 'Change tax rate?',
            content:
                'Your tax rate will change from '
                '${_percentFormat.format(widget.currentRate)} to '
                '${_percentFormat.format(newRate)}. It is added to the price '
                'buyers pay for your citizens\' goods.',
            confirmButtonText: 'Save',
            cancelButtonText: 'Cancel',
          ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _isSaving = true);
    final saved = await widget.onSave(newRate);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (saved) {
      showSuccessSnackbar(
        context,
        'Tax rate set to ${_percentFormat.format(newRate)}.',
      );
    } else {
      showErrorSnackbar(context, 'The tax rate could not be saved.');
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Tax rate',
      icon: Icons.percent,
      colorTheme: AppColorThemes.diamond,
      actionLabel: 'How tax works',
      onActionPressed:
          () => PolicyHelpDialog.show(context, PolicyHelpTopic.tax),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCurrentRate(),
          const SizedBox(height: 12),
          RatePercentInput(
            value: _draftRate,
            min: TaxRateCard.minRate,
            max: TaxRateCard.maxRate,
            enabled: !_isSaving,
            onChanged: (rate) => setState(() => _draftRate = rate),
          ),
          if (_draftRate > TaxRateCard.highRateWarning) ...[
            const SizedBox(height: 8),
            _buildHighRateWarning(),
          ],
          const SizedBox(height: 16),
          _buildRevenuePreview(),
          const SizedBox(height: 16),
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildCurrentRate() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _percentFormat.format(widget.currentRate),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppColors.diamondBlueDark,
          ),
        ),
        const SizedBox(width: 10),
        const Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: Text(
            'current sales tax',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildHighRateWarning() {
    return const Row(
      children: [
        Icon(
          Icons.warning_amber_rounded,
          size: 18,
          color: AppColors.warningAmberDark,
        ),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'High taxes raise prices for buyers and can slow your citizens\' '
            'trade.',
            style: TextStyle(fontSize: 13, color: AppColors.warningAmberDark),
          ),
        ),
      ],
    );
  }

  /// Estimated daily revenue now and at the draft rate, plus the real
  /// figure from the cron.
  Widget _buildRevenuePreview() {
    final currentEstimate = _estimatedRevenue(widget.currentRate);
    final draftEstimate = _estimatedRevenue(_draftRate);
    final change = draftEstimate - currentEstimate;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Estimated daily revenue at current sales volume',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                _currencyFormat.format(currentEstimate),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (_hasChanges) ...[
                const Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                Text(
                  _currencyFormat.format(draftEstimate),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '(${change >= 0 ? '+' : '−'}'
                  '${_currencyFormat.format(change.abs())})',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color:
                        change >= 0
                            ? AppColors.emeraldGreenDark
                            : AppColors.errorRedDark,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Actual tax income: ${_currencyFormat.format(widget.taxIncomeDaily)}'
            ' / day',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed:
              _hasChanges && !_isSaving
                  ? () => setState(() => _draftRate = widget.currentRate)
                  : null,
          child: const Text('Reset'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: _hasChanges && !_isSaving ? _confirmAndSave : null,
          icon:
              _isSaving
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                  : const Icon(Icons.save_outlined, size: 20),
          label: const Text('Save'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.diamondBlueDark,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
