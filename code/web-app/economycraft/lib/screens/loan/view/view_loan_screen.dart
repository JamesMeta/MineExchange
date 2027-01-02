import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/common_widgets/app_bar_leading.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/screens/loan/view/widgets/loan_details.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Loads and shows the loan whose id is in the address.
class ViewLoanScreen extends StatefulWidget {
  /// Null if the address has no valid id.
  final int? loanId;

  const ViewLoanScreen({super.key, required this.loanId});

  @override
  State<ViewLoanScreen> createState() => _ViewLoanScreenState();
}

class _ViewLoanScreenState extends State<ViewLoanScreen> {
  /// Null if loading failed. Holds a null loan if the player has no such loan.
  late Future<({Loan? loan})?> _loanFuture;

  @override
  void initState() {
    super.initState();
    _loanFuture = _fetchLoan();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          _buildBackground(),
          Center(child: _buildMainCard(screenSize)),
        ],
      ),
    );
  }

  // ── AppBar ───────────────────────────────────────────────────────────────────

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
            'Loan Details',
            style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      centerTitle: true,
      backgroundColor: AppColors.diamondBlueLight,
      leadingWidth: AppBarLeading.widthOf(context),
      leading: AppBarLeading(onBackPressed: () => context.pop()),
    );
  }

  // ── Background ───────────────────────────────────────────────────────────────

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

  // ── Main Card ────────────────────────────────────────────────────────────────

  Widget _buildMainCard(Size screenSize) {
    return Container(
      width: screenSize.width * 0.6,
      height: screenSize.height * 0.9,
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowCard,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: FutureContent<({Loan? loan})>(
        future: _loanFuture,
        fillsHeight: true,
        skeleton: const Center(
          child: CircularProgressIndicator(color: AppColors.diamondBlue),
        ),
        error: Center(
          child: LoadErrorMessage(
            message: 'Could not load this loan.',
            onRetry: _retry,
          ),
        ),
        builder: (context, result) {
          final loan = result.loan;
          return loan == null ? _buildNotFound() : LoanDetails(loan: loan);
        },
      ),
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, color: AppColors.textMuted, size: 60),
          const SizedBox(height: 16),
          const Text(
            'You don\'t have a loan with this number.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => context.go('/home/loans'),
            child: const Text('See your loans'),
          ),
        ],
      ),
    );
  }

  // ── Data ─────────────────────────────────────────────────────────────────────

  void _retry() {
    setState(() {
      _loanFuture = _fetchLoan();
    });
  }

  /// Looks only through the player's own loans, so the address can't be used to
  /// open someone else's.
  Future<({Loan? loan})?> _fetchLoan() async {
    final loans = await SupabaseHelper.loan.getUsersLoans();
    if (loans == null) return null;
    return (loan: loans.where((loan) => loan.id == widget.loanId).firstOrNull);
  }
}
