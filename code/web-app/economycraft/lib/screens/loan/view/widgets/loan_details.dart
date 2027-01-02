import 'package:economycraft/classes/interest_rate_format.dart';
import 'package:economycraft/classes/loan_calculator.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One loan's amounts and terms, and the controls for paying it off. A paid off
/// loan only shows its totals.
class LoanDetails extends StatefulWidget {
  final Loan loan;

  const LoanDetails({super.key, required this.loan});

  @override
  State<LoanDetails> createState() => _LoanDetailsState();
}

class _LoanDetailsState extends State<LoanDetails> with SnackbarService {
  // ── State ────────────────────────────────────────────────────────────────────

  late bool _autoPay = widget.loan.autoPay;
  late double _paymentAmount = widget.loan.currentPaymentAmount;
  final TextEditingController _paymentController = TextEditingController();
  bool _isSubmittingPayment = false;
  bool _isSavingAutoPay = false;

  // ── Design Constants ─────────────────────────────────────────────────────────

  static const Color _accentTeal = Color.fromARGB(255, 74, 237, 217);
  static const Color _accentTealLight = Color.fromARGB(255, 229, 255, 252);
  static const Color _accentGreen = Color.fromARGB(255, 23, 221, 97);
  static const Color _headerBg = Color.fromARGB(255, 233, 233, 233);
  static const Color _textDark = Color.fromARGB(255, 50, 50, 50);
  static const Color _fixedRateText = Color.fromARGB(255, 0, 150, 136);
  static const Color _variableRateText = Color.fromARGB(255, 230, 130, 0);
  static const Color _variableRateLight = Color.fromARGB(255, 255, 243, 224);
  static const Color _errorRed = Color.fromARGB(255, 198, 40, 40);
  static const Color _missedPaymentBg = Color.fromARGB(255, 255, 235, 238);

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  // ── Computed Properties ───────────────────────────────────────────────────────

  Loan get _loan => widget.loan;

  /// Whether the next installment will be paid in full.
  String get _nextInstallmentNote {
    if (_autoPay) return 'Auto-pay will take this';
    if (_paymentAmount <= 0) return 'Nothing pledged yet';
    final shortfall = _loan.nextInstallmentDue - _paymentAmount;
    // Ignore shortfalls under a cent, from rounding
    if (shortfall < 0.005) return 'Covered by your pledge';
    return '${_formatCurrency(shortfall)} more than your pledge';
  }

  /// Generate amortisation data-points: remaining principal after each weekly
  /// installment, starting from the current principal, until payoff.
  List<PriceVsTime> get _amortisationPoints {
    final points = <PriceVsTime>[];

    DateTime date;
    try {
      date = DateTime.parse(_loan.nextPaymentDue);
    } catch (_) {
      date = DateTime.now();
    }

    final remaining = LoanCalculator.remainingPrincipals(
      principal: _loan.currentPrincipal,
      weeklyRate: _loan.currentInterestRate,
      weeks: _loan.remainingInstallments,
    );

    // The first point is the current principal, a week before the next payment.
    for (final (week, principal) in remaining.indexed) {
      points.add(
        PriceVsTime(
          time: date.add(Duration(days: 7 * (week - 1))),
          price: principal,
        ),
      );
    }

    return points;
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryBadgesRow(),
                const SizedBox(height: 20),
                _buildInfoGrid(),
                if (!_loan.isPaidOff) ...[
                  const SizedBox(height: 24),
                  _buildAutoPayToggleCard(),
                  const SizedBox(height: 24),
                  _buildAmortisationChart(),
                  const SizedBox(height: 24),
                  _buildMakePaymentCard(),
                ],
              ],
            ),
          ),
        ),
        _buildFooter(),
      ],
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: _headerBg,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Loan #${_loan.id}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Opened ${_formatDate(_loan.createdAt)}',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ],
          ),
          _buildRateTypeBadge(),
        ],
      ),
    );
  }

  // ── Summary Badges Row ───────────────────────────────────────────────────────

  Widget _buildSummaryBadgesRow() {
    if (_loan.isPaidOff) {
      return _buildBadge(
        icon: Icons.check_circle_outline,
        label: 'Paid off',
        bgColor: AppColors.emeraldGreenLight,
        textColor: AppColors.emeraldGreenDark,
      );
    }

    return Row(
      children: [
        if (_loan.missedPayments > 0) ...[
          _buildBadge(
            icon: Icons.warning_amber_rounded,
            label:
                '${_loan.missedPayments} Missed Payment${_loan.missedPayments > 1 ? 's' : ''}',
            bgColor: _missedPaymentBg,
            textColor: _errorRed,
          ),
          const SizedBox(width: 8),
        ],
        _buildBadge(
          icon: Icons.schedule,
          label: '${_loan.remainingInstallments} Installments Left',
          bgColor: _accentTealLight,
          textColor: _fixedRateText,
        ),
      ],
    );
  }

  Widget _buildBadge({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ── Info Grid ────────────────────────────────────────────────────────────────

  Widget _buildInfoGrid() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildInfoTile(
          icon: Icons.flag_outlined,
          label: 'Starting Principal',
          value: _formatCurrency(_loan.startingPrincipal),
          accent: Colors.blueGrey,
        ),
        _buildInfoTile(
          icon: Icons.payments_outlined,
          label: 'Total Paid',
          value: _formatCurrency(_loan.totalPaid),
          accent: _accentGreen,
        ),
        _buildInfoTile(
          icon: Icons.money,
          label:
              _loan.isPaidOff
                  ? 'Total Interest Charged'
                  : 'Interest Charged So Far',
          value: _formatCurrency(_loan.interestCharged),
          accent: _variableRateText,
        ),
        _buildInfoTile(
          icon: Icons.percent,
          label: 'Interest Rate',
          value: InterestRateFormat.weekly(_loan.currentInterestRate),
          accent: _loan.fixedRate ? _fixedRateText : _variableRateText,
        ),
        if (!_loan.isPaidOff) ...[
          _buildInfoTile(
            icon: Icons.account_balance_wallet,
            label: 'Total Remaining',
            value: _formatCurrency(_loan.amountOwed),
            accent: _accentTeal,
          ),
          _buildInfoTile(
            icon: Icons.calculate_outlined,
            label: 'Next Installment',
            value: _formatCurrency(_loan.nextInstallmentDue),
            note: _nextInstallmentNote,
            accent: Colors.deepPurple,
          ),
          _buildInfoTile(
            icon: Icons.calendar_today,
            label: 'Next Payment Due',
            value: _formatDate(_loan.nextPaymentDue),
            accent: _accentTeal,
          ),
          _buildInfoTile(
            icon: Icons.payments,
            label: 'Weekly Pledge',
            value: _formatCurrency(_paymentAmount),
            accent: _accentGreen,
          ),
          _buildInfoTile(
            icon: Icons.warning_amber_rounded,
            label: 'Missed Payments',
            value: '${_loan.missedPayments}',
            accent: _loan.missedPayments > 0 ? _errorRed : _fixedRateText,
          ),
        ],
      ],
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
    String? note,
  }) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color.fromARGB(255, 220, 220, 220)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(20, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(height: 10),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(note, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          ],
        ],
      ),
    );
  }

  // ── Auto-Pay Toggle Card ─────────────────────────────────────────────────────

  Widget _buildAutoPayToggleCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color.fromARGB(255, 220, 220, 220)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(20, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color:
                  _autoPay
                      ? _accentGreen.withValues(alpha: 0.12)
                      : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.autorenew,
              color: _autoPay ? _accentGreen : Colors.grey[500],
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Auto-Pay',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _autoPay
                      ? 'Payments are automatically deducted each week.'
                      : 'Enable to automatically make payments each week.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Switch(
            value: _autoPay,
            activeColor: _accentGreen,
            onChanged: _isSavingAutoPay ? null : _toggleAutoPay,
          ),
        ],
      ),
    );
  }

  // ── Amortisation Chart ───────────────────────────────────────────────────────

  Widget _buildAmortisationChart() {
    return Container(
      height: 320,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color.fromARGB(255, 220, 220, 220)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(20, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Linegraph1Widget(
        title: 'Remaining Principal Over Time',
        subtitle: 'Principal',
        data: _amortisationPoints,
        xAxisLabel: 'Week',
        yAxisLabel: 'Principal (\$)',
      ),
    );
  }

  // ── Make a Payment Card ──────────────────────────────────────────────────────

  Widget _buildMakePaymentCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color.fromARGB(255, 220, 220, 220)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(20, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _accentTeal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: _accentTeal,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Set Your Weekly Pledge',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 46),
            child: Text(
              _autoPay
                  ? 'Auto-pay is on, so the full installment is taken and your '
                      'pledge is not used.'
                  : 'This amount will be taken from your account on each payment '
                      'date. Enter 0 to pledge nothing.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildPaymentTextField()),
              const SizedBox(width: 12),
              _buildSubmitPaymentButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentTextField() {
    return TextField(
      controller: _paymentController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      decoration: InputDecoration(
        hintText: 'Enter weekly pledge',
        prefixText: '\$ ',
        filled: true,
        fillColor: const Color.fromARGB(255, 248, 248, 248),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 220, 220, 220),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 220, 220, 220),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _accentTeal, width: 2),
        ),
      ),
    );
  }

  Widget _buildSubmitPaymentButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _isSubmittingPayment ? null : _submitPayment,
        icon:
            _isSubmittingPayment
                ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                : const Icon(Icons.check_circle_outline, size: 18),
        label: const Text('Save Pledge'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accentTeal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
          disabledBackgroundColor: Colors.grey[300],
        ),
      ),
    );
  }

  // ── Footer ───────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _accentTealLight, width: 1)),
      ),
      child: Text(
        'Illager Bank — your trusted lender',
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────────────────

  Widget _buildRateTypeBadge() {
    final isFixed = _loan.fixedRate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isFixed ? _accentTealLight : _variableRateLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isFixed ? 'Fixed Rate' : 'Variable Rate',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isFixed ? _fixedRateText : _variableRateText,
        ),
      ),
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────────

  /// Turns auto-pay on or off, and switches it back if it couldn't be saved.
  Future<void> _toggleAutoPay(bool value) async {
    setState(() {
      _autoPay = value;
      _isSavingAutoPay = true;
    });

    final isSaved = await SupabaseHelper.loan.updateLoanAutopaymentStatus(
      _loan,
      value,
    );
    if (!mounted) return;

    setState(() {
      if (isSaved != true) _autoPay = !value;
      _isSavingAutoPay = false;
    });
    if (isSaved != true) {
      showErrorSnackbar(
        context,
        'Could not change auto-pay. Please try again.',
      );
    }
  }

  /// Saves the amount to be taken at each weekly payment. 0 clears the pledge.
  Future<void> _submitPayment() async {
    final amount = double.tryParse(_paymentController.text.trim());
    if (amount == null) {
      showErrorSnackbar(context, 'Please enter a valid amount.');
      return;
    }

    setState(() => _isSubmittingPayment = true);

    final isSaved = await SupabaseHelper.loan.setLoanPaymentForPayPeriod(
      _loan,
      amount,
    );
    if (!mounted) return;

    setState(() {
      if (isSaved == true) _paymentAmount = amount;
      _isSubmittingPayment = false;
    });
    if (isSaved != true) {
      showErrorSnackbar(
        context,
        'Could not save your pledge. Please try again.',
      );
      return;
    }
    _paymentController.clear();
    showSuccessSnackbar(
      context,
      'Your weekly pledge is now ${_formatCurrency(amount)}.',
    );
  }

  // ── Formatting Helpers ────────────────────────────────────────────────────────

  String _formatCurrency(double value) => '\$${value.toStringAsFixed(2)}';

  String _formatDate(String rawDate) {
    try {
      final date = DateTime.parse(rawDate);
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return rawDate;
    }
  }
}
