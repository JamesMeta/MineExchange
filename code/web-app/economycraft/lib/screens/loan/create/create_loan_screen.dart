import 'dart:math';

import 'package:economycraft/classes/interest_rate_format.dart';
import 'package:economycraft/classes/loan_calculator.dart';
import 'package:economycraft/classes/loan_creation_result.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/app_bar_leading.dart';
import 'package:economycraft/common_widgets/inline_error_message.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/screens/loan/create/widgets/confirm_loan_creation_dialog_widget.dart';
import 'package:economycraft/screens/loan/create/widgets/loading_view_widget.dart';
import 'package:economycraft/screens/loan/create/widgets/terms_notice.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class CreateLoanScreen extends StatefulWidget {
  const CreateLoanScreen({super.key});

  @override
  State<CreateLoanScreen> createState() => _CreateLoanScreenState();
}

class _CreateLoanScreenState extends State<CreateLoanScreen>
    with SnackbarService {
  // ── State ──────────────────────────────────────────────────────────────────

  bool _isLoading = true;
  bool _hasLoadError = false;
  bool _isCreatingLoan = false;
  String? _creationError;

  bool _stepMaxWeeklyPaymentLoaded = false;
  bool _stepMetricsLoaded = false;

  int get _loadedStepsCount {
    int count = 0;
    if (_stepMaxWeeklyPaymentLoaded) count++;
    if (_stepMetricsLoaded) count++;
    return count;
  }

  double get _loadingProgress => _loadedStepsCount / 2.0;

  /// What the player can still afford each week, after their current loans.
  double _maxWeeklyPayment = 0.0;
  double _interestRate = 0.0;
  double _inflation = 0.0;

  int _loanWeekDuration = 6;
  double _loanAmount = 1.0;
  bool _fixedRate = false;
  bool _autoPay = false;
  bool _hasStartingAmount = false;

  /// Says how the terms the player picked were adjusted to fit their limit.
  String? _termsNotice;

  /// The terms when the current slider drag started. Each step of the drag
  /// starts from these, so dragging back undoes any adjustment.
  ({double amount, int weeks})? _termsBeforeDrag;

  final TextEditingController _loanAmountController = TextEditingController();

  // ── Design Constants ───────────────────────────────────────────────────────

  static const Color _accentTeal = Color.fromARGB(255, 74, 237, 217);
  static const Color _accentTealLight = Color.fromARGB(255, 229, 255, 252);
  static const Color _accentGreen = Color.fromARGB(255, 23, 221, 97);
  static const Color _headerBg = Color.fromARGB(255, 233, 233, 233);
  static const Color _cardShadow = Color.fromARGB(255, 189, 189, 189);
  static const Color _textDark = Color.fromARGB(255, 50, 50, 50);
  static const Color _fixedRateText = Color.fromARGB(255, 0, 150, 136);
  static const Color _variableRateText = Color.fromARGB(255, 230, 130, 0);
  static const Color _errorRed = Color.fromARGB(255, 198, 40, 40);
  static const Color _warningAmber = Color.fromARGB(255, 255, 152, 0);

  @override
  void initState() {
    super.initState();
    _getData();
  }

  @override
  void dispose() {
    _loanAmountController.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          _buildBackground(),
          Center(child: _buildMainCard(screenWidth, screenHeight)),
        ],
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/illager_symbol.png',
            fit: BoxFit.cover,
            width: 48,
            height: 48,
          ),
          const SizedBox(width: 16),
          const Text(
            'New Illager Loan',
            style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      centerTitle: true,
      backgroundColor: _accentTealLight,
      leadingWidth: AppBarLeading.widthOf(context),
      leading: AppBarLeading(onBackPressed: () => context.pop()),
    );
  }

  // ── Background ─────────────────────────────────────────────────────────────

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(
            'assets/images/background_images/quartz_background.png',
          ),
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  // ── Main Card ──────────────────────────────────────────────────────────────

  Widget _buildMainCard(double screenWidth, double screenHeight) {
    return Container(
      width: screenWidth * 0.6,
      height: screenHeight * 0.9,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: _cardShadow, blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          Expanded(
            child:
                _isLoading
                    ? LoadingViewWidget(
                      loadingProgress: _loadingProgress,
                      loadedStepsCount: _loadedStepsCount,
                      stepMaxWeeklyPaymentLoaded: _stepMaxWeeklyPaymentLoaded,
                      stepMetricsLoaded: _stepMetricsLoaded,
                      accentTealLight: Colors.grey[200]!,
                      accentGreen: _accentGreen,
                      fixedRateText: _fixedRateText,
                      textDark: _textDark,
                    )
                    : _hasLoadError
                    ? _buildLoadError()
                    : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildEconomicMetricsRow(),
                          const SizedBox(height: 20),
                          _buildMaxWeeklyPaymentCard(),
                          const SizedBox(height: 24),
                          _buildLoanAmountSlider(),
                          const SizedBox(height: 24),
                          _buildLoanDurationSlider(),
                          if (_termsNotice != null) ...[
                            const SizedBox(height: 12),
                            TermsNotice(message: _termsNotice!),
                          ],
                          const SizedBox(height: 24),
                          _buildLoanOptionsRow(),
                          const SizedBox(height: 24),
                          _buildLoanSummaryGrid(),
                          const SizedBox(height: 24),
                          _buildAmortisationChart(),
                          const SizedBox(height: 24),
                          if (!_canBorrow) ...[
                            _buildCannotBorrowNotice(),
                            const SizedBox(height: 16),
                          ],
                          if (_creationError != null) ...[
                            InlineErrorMessage(message: _creationError!),
                            const SizedBox(height: 12),
                          ],
                          // Pressing the button is not a tap outside the
                          // amount field: the button applies the amount itself
                          TextFieldTapRegion(child: _buildCreateLoanButton()),
                        ],
                      ),
                    ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  // ── Load Error ─────────────────────────────────────────────────────────────

  /// Shown instead of the form: without the real rate and payment limit, the
  /// loan terms on it would be wrong.
  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: _errorRed, size: 60),
          const SizedBox(height: 16),
          const Text(
            'Could not load your loan options.',
            style: TextStyle(fontSize: 16, color: _textDark),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _getData,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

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
              const Text(
                'Create a New Loan',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Configure your loan terms below',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _accentTealLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.account_balance,
                  size: 14,
                  color: _fixedRateText,
                ),
                const SizedBox(width: 6),
                Text(
                  'Illager Bank',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _fixedRateText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Economic Metrics Row ───────────────────────────────────────────────────

  Widget _buildEconomicMetricsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoTile(
            icon: Icons.trending_up,
            label: 'Current Inflation Rate',
            value: '${(_inflation * 100).toStringAsFixed(2)}%',
            accent: _warningAmber,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildInfoTile(
            icon: Icons.percent,
            label: 'Current Interest Rate',
            value: InterestRateFormat.weekly(_interestRate),
            accent: _fixedRateText,
          ),
        ),
      ],
    );
  }

  // ── Max Weekly Payment Card ────────────────────────────────────────────────

  Widget _buildMaxWeeklyPaymentCard() {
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
              color: _accentGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: _accentGreen,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Max Weekly Payment',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'What you can afford to pay each week on a new loan, after '
                  'the payments on your current loans.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Text(
            _formatCurrency(_maxWeeklyPayment),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _accentGreen,
            ),
          ),
        ],
      ),
    );
  }

  // ── Loan Amount Slider ─────────────────────────────────────────────────────

  Widget _buildLoanAmountSlider() {
    final double effectiveMax = max(_minLoanAmount, _maxLoanFor(_maxWeeks));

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
                  Icons.attach_money,
                  color: _accentTeal,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Loan Amount',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const Spacer(),
              Text(
                _formatCurrency(_loanAmount),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _accentTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _accentTeal,
              inactiveTrackColor: _accentTealLight,
              thumbColor: _accentTeal,
              overlayColor: _accentTeal.withValues(alpha: 0.2),
              valueIndicatorColor: _accentTeal,
              valueIndicatorTextStyle: const TextStyle(color: Colors.white),
            ),
            child: Slider(
              value: _loanAmount.clamp(1.0, effectiveMax),
              min: 1.0,
              max: effectiveMax,
              label: _formatCurrency(_loanAmount),
              onChangeStart: (_) => _startDrag(),
              onChangeEnd: (_) => _termsBeforeDrag = null,
              onChanged:
                  (value) => _changeTerms(
                    amount: double.parse(value.toStringAsFixed(2)),
                  ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min: ${_formatCurrency(1.0)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              SizedBox(
                width: 180,
                child: TextField(
                  controller: _loanAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: InputDecoration(
                    hintText: 'Enter exact amount',
                    prefixText: '\$ ',
                    filled: true,
                    fillColor: const Color.fromARGB(255, 248, 248, 248),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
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
                      borderSide: const BorderSide(
                        color: _accentTeal,
                        width: 2,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => _applyTypedAmount(),
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _applyTypedAmount();
                  },
                ),
              ),
              Text(
                'Max: ${_formatCurrency(effectiveMax)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loan Duration Slider ───────────────────────────────────────────────────

  Widget _buildLoanDurationSlider() {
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
                  color: Colors.deepPurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_today,
                  color: Colors.deepPurple,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Loan Duration',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const Spacer(),
              Text(
                _formatWeeks(_loanWeekDuration),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.deepPurple,
              inactiveTrackColor: Colors.deepPurple.withValues(alpha: 0.15),
              thumbColor: Colors.deepPurple,
              overlayColor: Colors.deepPurple.withValues(alpha: 0.2),
              valueIndicatorColor: Colors.deepPurple,
              valueIndicatorTextStyle: const TextStyle(color: Colors.white),
            ),
            child: Slider(
              value: _loanWeekDuration.toDouble(),
              min: 1,
              max: 12,
              divisions: 11,
              label: _formatWeeks(_loanWeekDuration),
              onChangeStart: (_) => _startDrag(),
              onChangeEnd: (_) => _termsBeforeDrag = null,
              onChanged: (value) => _changeTerms(weeks: value.round()),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1 week',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              Text(
                '12 weeks',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Loan Options Row (Fixed Rate + Auto-Pay) ───────────────────────────────

  Widget _buildLoanOptionsRow() {
    return Row(
      children: [
        Expanded(child: _buildFixedRateToggle()),
        const SizedBox(width: 16),
        Expanded(child: _buildAutoPayToggle()),
      ],
    );
  }

  Widget _buildFixedRateToggle() {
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
                  _fixedRate
                      ? _fixedRateText.withValues(alpha: 0.12)
                      : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.lock_outline,
              color: _fixedRate ? _fixedRateText : Colors.grey[500],
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fixed Rate',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _fixedRate
                      ? 'Locked at ${InterestRateFormat.weekly(_effectiveRate)}, '
                          '$_fixedRatePremiumLabel above the current rate.'
                      : 'The rate can change. Fixing it adds '
                          '$_fixedRatePremiumLabel to the weekly rate.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Switch(
            value: _fixedRate,
            activeColor: _fixedRateText,
            onChanged: (value) => _changeTerms(fixedRate: value),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoPayToggle() {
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
                      ? 'Payments deducted automatically.'
                      : 'Enable automatic weekly payments.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Switch(
            value: _autoPay,
            activeColor: _accentGreen,
            onChanged: (value) => setState(() => _autoPay = value),
          ),
        ],
      ),
    );
  }

  // ── Loan Summary Grid ──────────────────────────────────────────────────────

  Widget _buildLoanSummaryGrid() {
    final double weeklyPayment = _calculateWeeklyPayment();
    final double totalRepayment = weeklyPayment * _loanWeekDuration;
    final double totalInterest = totalRepayment - _loanAmount;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildInfoTile(
          icon: Icons.attach_money,
          label: 'Loan Principal',
          value: _formatCurrency(_loanAmount),
          accent: _accentTeal,
        ),
        _buildInfoTile(
          icon: Icons.payments_outlined,
          label: 'Weekly Payment',
          value: _formatCurrency(weeklyPayment),
          accent: _accentGreen,
        ),
        _buildInfoTile(
          icon: Icons.money,
          label: 'Total Interest',
          value: _formatCurrency(totalInterest < 0 ? 0 : totalInterest),
          accent: _variableRateText,
        ),
        _buildInfoTile(
          icon: Icons.account_balance_wallet,
          label: 'Total Repayment',
          value: _formatCurrency(totalRepayment),
          accent: Colors.deepPurple,
        ),
        _buildInfoTile(
          icon: Icons.percent,
          label: 'Effective Interest Rate',
          value: InterestRateFormat.weekly(_effectiveRate),
          accent: _fixedRate ? _fixedRateText : _variableRateText,
        ),
        _buildInfoTile(
          icon: Icons.calendar_today,
          label: 'Duration',
          value: _formatWeeks(_loanWeekDuration),
          accent: Colors.blueGrey,
        ),
      ],
    );
  }

  // ── Amortisation Chart ─────────────────────────────────────────────────────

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
        title: 'Projected Remaining Principal',
        subtitle: 'Principal',
        data: _buildProjectedAmortisationPoints(),
        xAxisLabel: 'Week',
        yAxisLabel: 'Principal (\$)',
      ),
    );
  }

  List<PriceVsTime> _buildProjectedAmortisationPoints() {
    final now = DateTime.now();
    final remaining = LoanCalculator.remainingPrincipals(
      principal: _loanAmount,
      weeklyRate: _effectiveRate,
      weeks: _loanWeekDuration,
    );

    return [
      for (final (week, principal) in remaining.indexed)
        PriceVsTime(time: now.add(Duration(days: 7 * week)), price: principal),
    ];
  }

  // ── Create Loan Button ─────────────────────────────────────────────────────

  Widget _buildCannotBorrowNotice() {
    return const Text(
      'You can\'t take out a loan right now. Your recent income is too low, or '
      'your current loans already use all you can afford each week.',
      style: TextStyle(fontSize: 13, color: _errorRed),
    );
  }

  Widget _buildCreateLoanButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed:
            _isCreatingLoan || !_canBorrow ? null : _confirmAndCreateLoan,
        icon:
            _isCreatingLoan
                ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                : const Icon(Icons.check_circle_outline, size: 20),
        label: const Text(
          'Create Loan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accentGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
          disabledBackgroundColor: Colors.grey[300],
        ),
      ),
    );
  }

  // ── Footer ─────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _accentTealLight, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Illager Bank — your trusted lender',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'All loans subject to terms & conditions',
              textAlign: TextAlign.end,
              style: TextStyle(color: Colors.grey[500], fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // ── Info Tile (reusable) ───────────────────────────────────────────────────

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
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
        ],
      ),
    );
  }

  // ── Confirmation Dialog & Loan Creation ────────────────────────────────────

  Future<void> _confirmAndCreateLoan() async {
    // The button can be pressed with the keyboard while an amount is typed
    if (_applyTypedAmount()) {
      // Don't ask to confirm an amount the player hasn't seen yet
      setState(() {
        _creationError =
            '$_termsNotice Check the new terms, then press Create Loan again.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => ConfirmLoanCreationDialogWidget(
            fixedRate: _fixedRate,
            autoPay: _autoPay,
            loanAmount: _loanAmount,
            loanWeekDuration: _loanWeekDuration,
            weeklyRate: _effectiveRate,
            weeklyPayment: _calculateWeeklyPayment(),
            formatCurrency: _formatCurrency,
          ),
    );

    if (confirmed == true) {
      await _executeLoanCreation();
    }
  }

  Future<void> _executeLoanCreation() async {
    setState(() {
      _isCreatingLoan = true;
      _creationError = null;
    });

    final result = await createLoan(
      _loanAmount,
      _loanWeekDuration,
      _fixedRate,
      _autoPay,
    );
    if (!mounted) return;

    if (result == LoanCreationResult.created) {
      showSuccessSnackbar(context, 'Loan created successfully!');
      context.pop(true);
      return;
    }
    setState(() {
      _isCreatingLoan = false;
      _creationError = _errorMessage(result);
    });
    // The limit shown is out of date
    if (result == LoanCreationResult.overLimit) await _getData();
  }

  String? _errorMessage(LoanCreationResult result) => switch (result) {
    LoanCreationResult.created => null,
    LoanCreationResult.overLimit =>
      'That loan was over your borrowing limit, so it was not created. The '
          'limit on this page is now up to date.',
    LoanCreationResult.rateUnavailable =>
      'There is no current interest rate, so loans can\'t be created right '
          'now. Please try again later.',
    LoanCreationResult.failed => 'The loan was not created. Please try again.',
    LoanCreationResult.unconfirmed =>
      'We could not confirm whether the loan was created. Check your loans '
          'before trying again, so you don\'t take out two.',
  };

  // ── Loan Terms ─────────────────────────────────────────────────────────────

  static const double _minLoanAmount = 1.0;
  static const int _maxWeeks = LoanCalculator.maxDurationWeeks;

  static final String _fixedRatePremiumLabel =
      '${(LoanCalculator.fixedRatePremium * 100).toStringAsFixed(0)} '
      'percentage points';

  /// The weekly rate this loan would have, including the fixed rate premium.
  double get _effectiveRate =>
      _fixedRate
          ? _interestRate + LoanCalculator.fixedRatePremium
          : _interestRate;

  /// Whether the player can afford even the smallest loan.
  bool get _canBorrow => _maxLoanFor(_maxWeeks) >= _minLoanAmount;

  /// The most the player can borrow over [weeks]. The database enforces the
  /// same limit when the loan is created.
  double _maxLoanFor(int weeks) => LoanCalculator.maxPrincipal(
    payment: _maxWeeklyPayment,
    weeklyRate: _effectiveRate,
    weeks: weeks,
  );

  void _setLoanAmount(double amount) {
    _loanAmount = amount;
    _loanAmountController.text = amount.toStringAsFixed(2);
  }

  void _startDrag() {
    _termsBeforeDrag = (amount: _loanAmount, weeks: _loanWeekDuration);
  }

  /// Changes the given terms, and adjusts the others if the loan would be over
  /// the player's limit.
  void _changeTerms({double? amount, int? weeks, bool? fixedRate}) {
    final current =
        _termsBeforeDrag ?? (amount: _loanAmount, weeks: _loanWeekDuration);
    setState(() {
      _fixedRate = fixedRate ?? _fixedRate;
      _creationError = null;
      _fitTerms(
        amount: amount ?? current.amount,
        weeks: weeks ?? current.weeks,
        canExtend: weeks == null,
      );
    });
  }

  /// Sets the terms to [amount] over [weeks], or the closest the player can
  /// afford: a longer loan if [canExtend], then a smaller one. Says what it
  /// adjusted in [_termsNotice].
  void _fitTerms({
    required double amount,
    required int weeks,
    required bool canExtend,
  }) {
    var fittedWeeks = weeks;
    while (canExtend &&
        fittedWeeks < _maxWeeks &&
        amount > _maxLoanFor(fittedWeeks)) {
      fittedWeeks++;
    }
    final maxAmount = max(_minLoanAmount, _maxLoanFor(fittedWeeks));
    final fittedAmount = amount.clamp(_minLoanAmount, maxAmount);

    _loanWeekDuration = fittedWeeks;
    _setLoanAmount(fittedAmount);

    final changes = [
      if (fittedAmount < amount)
        'Amount lowered to ${_formatCurrency(fittedAmount)}, the most you can '
            'borrow over ${_formatWeeks(fittedWeeks)}.',
      if (fittedAmount > amount)
        'Amount raised to ${_formatCurrency(fittedAmount)}, the smallest loan.',
      if (fittedWeeks > weeks)
        'Duration extended to ${_formatWeeks(fittedWeeks)} to keep the weekly '
            'payment affordable.',
    ];
    // Without a limit to borrow under, the form says so instead
    _termsNotice = changes.isEmpty || !_canBorrow ? null : changes.join(' ');
  }

  /// Uses the amount typed in the text field. Returns whether the terms had to
  /// be adjusted, which [_termsNotice] then explains.
  bool _applyTypedAmount() {
    final text = _loanAmountController.text;
    // Nothing new was typed, so keep any notice about the current terms
    if (text == _loanAmount.toStringAsFixed(2)) return false;

    final typedAmount = double.tryParse(text);
    if (typedAmount == null) {
      setState(() {
        _setLoanAmount(_loanAmount);
        _termsNotice =
            'No amount was entered, so it is still '
            '${_formatCurrency(_loanAmount)}.';
      });
      return true;
    }

    _changeTerms(amount: typedAmount);
    return _termsNotice != null;
  }

  /// The weekly payment for the current selections.
  double _calculateWeeklyPayment() {
    return LoanCalculator.weeklyPayment(
      principal: _loanAmount,
      weeklyRate: _effectiveRate,
      weeks: _loanWeekDuration,
    );
  }

  // ── Data Loading ───────────────────────────────────────────────────────────

  Future<void> _getData() async {
    setState(() {
      _isLoading = true;
      _hasLoadError = false;
      _stepMaxWeeklyPaymentLoaded = false;
      _stepMetricsLoaded = false;
    });

    try {
      final p1 = SupabaseHelper.loan.calculateMaxWeeklyPayment().then((res) {
        if (mounted) setState(() => _stepMaxWeeklyPaymentLoaded = true);
        return res;
      });
      final p2 = SupabaseHelper.loan.getEconomyMetrics().then((res) {
        if (mounted) setState(() => _stepMetricsLoaded = true);
        return res;
      });

      final (maxWeeklyPayment, metrics) = await (p1, p2).wait;

      if (!mounted) return;

      if (maxWeeklyPayment == null || metrics == null) {
        setState(() {
          _isLoading = false;
          _hasLoadError = true;
        });
        return;
      }

      setState(() {
        _maxWeeklyPayment = maxWeeklyPayment;
        _interestRate = metrics.interestRate;
        _inflation = metrics.inflation;
        _isLoading = false;

        if (_hasStartingAmount) {
          // Reloaded: keep the player's choices if they still fit
          _fitTerms(
            amount: _loanAmount,
            weeks: _loanWeekDuration,
            canExtend: true,
          );
          return;
        }
        // Start at about half of what the player can borrow over this duration
        _hasStartingAmount = true;
        _setLoanAmount(
          max(
            _minLoanAmount,
            LoanCalculator.roundAmountBelow(_maxLoanFor(_loanWeekDuration) / 2),
          ),
        );
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasLoadError = true;
        });
      }
    }
  }

  // ── Backend calls ──────────────────────────────────────────────────────────

  Future<LoanCreationResult> createLoan(
    double principal,
    int durationWeeks,
    bool fixedRate,
    bool autoPay,
  ) async {
    return await SupabaseHelper.loan.createLoan(
      principal,
      durationWeeks,
      fixedRate,
      autoPay,
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _formatWeeks(int weeks) => '$weeks week${weeks != 1 ? 's' : ''}';

  String _formatCurrency(double value) => '\$${value.toStringAsFixed(2)}';
}
