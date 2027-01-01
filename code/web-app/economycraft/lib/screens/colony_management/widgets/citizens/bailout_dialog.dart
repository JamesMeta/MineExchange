import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/common_widgets/form_skeleton.dart';
import 'package:economycraft/common_widgets/loading_transition.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// What the owner did in the bailout dialog.
enum BailoutResult {
  /// Paid towards the citizen's loan from the owner's balance.
  paid,

  /// Took the loan over: the debt is now the owner's.
  assumed,
}

/// How the owner chooses to help with a defaulted loan.
enum _BailoutOption {
  coverMissed(
    'Cover missed payments',
    'Pays an estimate of the installments this citizen has missed.',
  ),
  payOff('Pay off loan', 'Pays everything still owed on this loan.'),
  custom('Custom amount', 'Pay any amount up to what is still owed.'),
  assume(
    'Take over the loan',
    'Pay nothing now. The debt moves from the citizen to you.',
  );

  final String label;
  final String description;

  const _BailoutOption(this.label, this.description);
}

/// Lets a colony owner pay towards a citizen's defaulted loan from their own
/// balance, or take the loan over, then performs it.
///
/// Pops a [BailoutResult] once it succeeds, or nothing if cancelled.
class BailoutDialog extends StatefulWidget {
  final String citizenName;
  final Loan loan;

  /// Loads the owner's current balance, or null if it could not be loaded.
  final Future<double?> Function() loadOwnerBalance;

  /// Pays [amount] towards the loan. Resolves to false if it failed.
  final Future<bool> Function(double amount) onBailOut;

  /// Moves the loan from the citizen to the owner. Resolves to false if it
  /// failed.
  final Future<bool> Function() onAssumeLoan;

  const BailoutDialog({
    super.key,
    required this.citizenName,
    required this.loan,
    required this.loadOwnerBalance,
    required this.onBailOut,
    required this.onAssumeLoan,
  });

  @override
  State<BailoutDialog> createState() => _BailoutDialogState();
}

class _BailoutDialogState extends State<BailoutDialog> {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  late final Future<double?> _balanceFuture;
  final TextEditingController _customAmountController = TextEditingController();

  _BailoutOption _option = _BailoutOption.coverMissed;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _balanceFuture = widget.loadOwnerBalance();
  }

  // ── Amounts ────────────────────────────────────────────────────────────────

  double get _amountOwed => widget.loan.currentPrincipal;

  double get _missedPaymentsTotal => widget.loan.estimatedMissedAmount;

  bool get _isAssuming => _option == _BailoutOption.assume;

  /// The amount paid now for the selected option, or null if a custom amount
  /// hasn't been entered.
  double? get _selectedAmount {
    return switch (_option) {
      _BailoutOption.coverMissed => _missedPaymentsTotal,
      _BailoutOption.payOff => _amountOwed,
      _BailoutOption.custom => double.tryParse(_customAmountController.text),
      _BailoutOption.assume => 0,
    };
  }

  /// Why the selected option can't go ahead, or null if it can. Taking the
  /// loan over costs nothing now, so it needs no balance check.
  String? _amountProblem(double? amount, double balance) {
    if (_isAssuming) return null;
    if (amount == null || amount <= 0) return 'Enter an amount above \$0.';
    if (amount > _amountOwed) {
      return 'That is more than the ${_currencyFormat.format(_amountOwed)} '
          'still owed.';
    }
    if (amount > balance) return 'You don\'t have enough money for this.';
    return null;
  }

  Future<void> _submit(double amount) async {
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final isAssuming = _isAssuming;
    final succeeded =
        isAssuming
            ? await widget.onAssumeLoan()
            : await widget.onBailOut(amount);
    if (!mounted) return;

    if (succeeded) {
      Navigator.of(
        context,
      ).pop(isAssuming ? BailoutResult.assumed : BailoutResult.paid);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _submitError =
          isAssuming
              ? 'The loan could not be taken over. Please try again.'
              : 'The bailout could not be completed. Please try again.';
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Stay open until the request finishes, so its result is shown.
      canPop: !_isSubmitting,
      child: FutureBuilder<double?>(
        future: _balanceFuture,
        builder: (context, snapshot) {
          final isLoading = snapshot.connectionState == ConnectionState.waiting;
          final balance = snapshot.data;
          final amount = _selectedAmount;
          final problem =
              balance == null ? null : _amountProblem(amount, balance);
          final canSubmit =
              !_isSubmitting &&
              balance != null &&
              amount != null &&
              problem == null;

          return AlertDialog(
            backgroundColor: AppColors.surfaceWhite,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            icon: _buildIcon(),
            title: Text(
              'Bail out ${widget.citizenName}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SizedBox(
              width: 440,
              child: LoadingTransition(
                stage: isLoading,
                child:
                    isLoading
                        ? const FormSkeleton(
                          blockHeights: [70, 60, 60, 60, 60, 60],
                        )
                        : balance == null
                        ? const Text(
                          'Could not load your balance. Please try again later.',
                          style: TextStyle(color: AppColors.errorRedDark),
                        )
                        : _buildForm(balance, amount, problem),
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actions: [
              TextButton(
                onPressed:
                    _isSubmitting ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: canSubmit ? () => _submit(amount) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emeraldGreenDark,
                  foregroundColor: Colors.white,
                ),
                child:
                    _isSubmitting
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : Text(_submitLabel(amount)),
              ),
            ],
          );
        },
      ),
    );
  }

  String _submitLabel(double? amount) {
    if (_isAssuming) return 'Take over loan';
    if (amount == null || amount <= 0) return 'Bail out';
    return 'Pay ${_currencyFormat.format(amount)}';
  }

  Widget _buildIcon() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.emeraldGreenLight,
      ),
      child: const Icon(
        Icons.volunteer_activism_outlined,
        color: AppColors.emeraldGreenDark,
        size: 26,
      ),
    );
  }

  Widget _buildForm(double balance, double? amount, String? problem) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLoanSummary(),
          const SizedBox(height: 16),
          for (final option in _BailoutOption.values) _buildOptionTile(option),
          if (_option == _BailoutOption.custom) ...[
            const SizedBox(height: 8),
            _buildCustomAmountField(),
          ],
          const SizedBox(height: 16),
          _isAssuming
              ? _buildAssumePreview(balance)
              : _buildBalancePreview(balance, amount),
          if (problem != null && amount != null && amount > 0) ...[
            const SizedBox(height: 8),
            Text(
              problem,
              style: const TextStyle(color: AppColors.errorRedDark),
            ),
          ],
          if (_submitError != null) ...[
            const SizedBox(height: 8),
            Text(
              _submitError!,
              style: const TextStyle(color: AppColors.errorRedDark),
            ),
          ],
        ],
      ),
    );
  }

  void _selectOption(_BailoutOption option) {
    if (_isSubmitting) return;
    setState(() => _option = option);
  }

  Widget _buildLoanSummary() {
    final loan = widget.loan;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorRedLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildSummaryRow('Still owed', _currencyFormat.format(_amountOwed)),
          _buildSummaryRow(
            'Missed payments',
            '${loan.missedPayments} × '
                '~${_currencyFormat.format(loan.estimatedInstallment)}',
            valueColor: AppColors.errorRedDark,
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(_BailoutOption option) {
    final optionAmount = switch (option) {
      _BailoutOption.coverMissed => _currencyFormat.format(
        _missedPaymentsTotal,
      ),
      _BailoutOption.payOff => _currencyFormat.format(_amountOwed),
      _BailoutOption.custom => null,
      _BailoutOption.assume => '${_currencyFormat.format(0)} now',
    };

    final isSelected = option == _option;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color:
            isSelected ? AppColors.emeraldGreenLight : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _selectOption(option),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    isSelected ? AppColors.emeraldGreenDark : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color:
                      isSelected
                          ? AppColors.emeraldGreenDark
                          : AppColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        option.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (optionAmount != null)
                  Text(
                    optionAmount,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomAmountField() {
    return TextField(
      controller: _customAmountController,
      enabled: !_isSubmitting,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
        labelText: 'Amount',
        prefixText: '\$ ',
        border: OutlineInputBorder(),
      ),
    );
  }

  Widget _buildBalancePreview(double balance, double? amount) {
    final balanceAfter = balance - (amount ?? 0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          _buildSummaryRow('Your balance', _currencyFormat.format(balance)),
          _buildSummaryRow(
            'Your balance after',
            _currencyFormat.format(balanceAfter),
            valueColor:
                balanceAfter < 0
                    ? AppColors.errorRedDark
                    : AppColors.emeraldGreenDark,
          ),
        ],
      ),
    );
  }

  /// What changes when the owner takes the loan over: they pay nothing now
  /// but owe the remaining balance, missed payments included.
  Widget _buildAssumePreview(double balance) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmberLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSummaryRow('Your balance', _currencyFormat.format(balance)),
          _buildSummaryRow(
            'You will owe',
            _currencyFormat.format(_amountOwed),
            valueColor: AppColors.warningAmberDark,
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.citizenName} will no longer owe anything on this loan. '
            'Its missed payments become yours, and future payments are taken '
            'from your account.',
            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }
}
