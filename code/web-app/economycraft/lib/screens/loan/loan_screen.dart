import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/common_widgets/app_bar_leading.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/screens/loan/widgets/loan_list_tile_widget.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LoanScreen extends StatefulWidget {
  const LoanScreen({super.key});

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen>
    with ReloadOnReturn<LoanScreen> {
  late Future<List<Loan>?> _currentLoans;

  @override
  void initState() {
    _currentLoans = getCurrentLoans();
    super.initState();
  }

  @override
  void onReturn() => _refreshLoans();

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

  // ── AppBar ──────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/illager_symbol.png',
            fit: BoxFit.cover,
            width: 48,
            height: 48,
          ),
          const SizedBox(width: 16),
          const Text(
            'Illager Loans',
            style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      centerTitle: true,
      backgroundColor: const Color.fromARGB(255, 229, 255, 252),
      leadingWidth: AppBarLeading.widthOf(context),
      leading: AppBarLeading(onBackPressed: () => context.pop()),
    );
  }

  // ── Background ──────────────────────────────────────────────────────────────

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

  // ── Main Card ───────────────────────────────────────────────────────────────

  Widget _buildMainCard(double screenWidth, double screenHeight) {
    return Container(
      width: screenWidth * 0.6,
      height: screenHeight * 0.9,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(255, 189, 189, 189),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), _buildLoanList(), _buildFooter()],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color.fromARGB(255, 233, 233, 233),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Your Current Loans',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          _buildNewLoanButton(),
        ],
      ),
    );
  }

  Widget _buildNewLoanButton() {
    return ElevatedButton.icon(
      onPressed: _navigateToNewLoan,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('New Loan'),
      style: ElevatedButton.styleFrom(
        backgroundColor: Color.fromARGB(255, 23, 221, 97),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
      ),
    );
  }

  // ── Loan List ───────────────────────────────────────────────────────────────

  Widget _buildLoanList() {
    return Expanded(
      child: FutureContent<List<Loan>>(
        future: _currentLoans,
        skeleton: _buildLoadingState(),
        error: _buildErrorState(),
        fillsHeight: true,
        builder:
            (context, loans) =>
                loans.isEmpty ? _buildEmptyState() : _buildLoanListView(loans),
      ),
    );
  }

  Widget _buildLoanListView(List<Loan> loans) {
    final currentLoans = loans.where((loan) => !loan.isPaidOff);
    final paidOffLoans = loans.where((loan) => loan.isPaidOff);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (currentLoans.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: _buildEmptyState(),
          ),
        ...currentLoans.map(_buildLoanTile),
        if (paidOffLoans.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 12),
            child: Text(
              'Paid Off',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...paidOffLoans.map(_buildLoanTile),
        ],
      ],
    );
  }

  Widget _buildLoanTile(Loan loan) {
    return LoanListTileWidget(
      loan: loan,
      onTap: () => _navigateToLoanDetail(loan),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(
          Color.fromARGB(255, 74, 237, 217),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 60),
          SizedBox(height: 16),
          Text('Could not load your loans', style: TextStyle(fontSize: 16)),
          SizedBox(height: 8),
          Text(
            'Press Refresh below to try again.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_outlined,
            color: Colors.grey[400],
            size: 60,
          ),
          const SizedBox(height: 16),
          const Text(
            'No active loans',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Apply for a loan to get started.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ── Footer ──────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color.fromARGB(255, 229, 255, 252), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Illager Bank — your trusted lender',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          TextButton.icon(
            onPressed: _refreshLoans,
            icon: const Icon(
              Icons.refresh,
              size: 18,
              color: Color.fromARGB(255, 74, 237, 217),
            ),
            label: const Text(
              'Refresh',
              style: TextStyle(color: Color.fromARGB(255, 74, 237, 217)),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  // Both screens may change the loans, which [onReturn] reloads.

  void _navigateToLoanDetail(Loan loan) {
    context.go('/home/loans/view/${loan.id}');
  }

  void _navigateToNewLoan() {
    context.push("/home/loans/create");
  }

  // ── Data ────────────────────────────────────────────────────────────────────

  void _refreshLoans() {
    setState(() {
      _currentLoans = getCurrentLoans();
    });
  }

  Future<List<Loan>?> getCurrentLoans() {
    return SupabaseHelper.loan.getUsersLoans();
  }
}
