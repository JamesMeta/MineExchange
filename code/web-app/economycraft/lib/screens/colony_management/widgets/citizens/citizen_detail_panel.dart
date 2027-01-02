import 'package:economycraft/classes/interest_rate_format.dart';
import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_reputation_list.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_role_badge.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A citizen's balance, loans, market listings and reputation impact. Shows a prompt when no
/// citizen is selected.
class CitizenDetailPanel extends StatelessWidget {
  final ColonyCitizen? citizen;
  final bool isOwner;
  final String? jobName;

  /// Loads the reputation events a citizen caused, newest first.
  final Future<List<ReputationEvent>?> Function(int userId)
  loadReputationEvents;

  /// Opens the bailout flow for one of the citizen's loans. Resolves to true
  /// if the owner completed a bailout. The button only shows on loans with
  /// missed payments, and never on the owner's own loans.
  final Future<bool> Function(ColonyCitizen citizen, Loan loan) onBailOut;

  const CitizenDetailPanel({
    super.key,
    required this.citizen,
    required this.isOwner,
    required this.loadReputationEvents,
    required this.onBailOut,
    this.jobName,
  });

  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );
  static final _dateFormat = DateFormat('MMM d, yyyy');

  @override
  Widget build(BuildContext context) {
    final citizen = this.citizen;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child:
          citizen == null
              ? _buildNoSelection()
              : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(citizen),
                    const SizedBox(height: 20),
                    _buildSectionTitle('Loans', citizen.activeLoans.length),
                    const SizedBox(height: 8),
                    ..._buildLoans(citizen),
                    const SizedBox(height: 20),
                    _buildSectionTitle(
                      'Listings',
                      citizen.activeListings.length,
                    ),
                    const SizedBox(height: 8),
                    ..._buildProducts(citizen.activeListings),
                    const SizedBox(height: 20),
                    const Text(
                      'Reputation impact',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    CitizenReputationList(
                      citizen: citizen,
                      loadEvents: loadReputationEvents,
                    ),
                  ],
                ),
              ),
    );
  }

  Widget _buildNoSelection() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 40,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 10),
            Text(
              'Select a citizen to see their loans and listings.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(ColonyCitizen citizen) {
    final player = citizen.player;
    final isNegative = player.money < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          player.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        CitizenRoleBadge(isOwner: isOwner, isAi: player.ai, jobName: jobName),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color:
                isNegative
                    ? AppColors.errorRedLight
                    : AppColors.emeraldGreenLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Balance',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              Text(
                _currencyFormat.format(player.money),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color:
                      isNegative
                          ? AppColors.errorRedDark
                          : AppColors.emeraldGreenDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, int count) {
    return Text(
      '$title ($count)',
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildEmptyNote(String message) {
    return Text(message, style: const TextStyle(color: AppColors.textMuted));
  }

  // ── Loans ──────────────────────────────────────────────────────────────────

  List<Widget> _buildLoans(ColonyCitizen citizen) {
    final loans = citizen.activeLoans;
    if (loans.isEmpty) return [_buildEmptyNote('No active loans.')];
    return [for (final loan in loans) _buildLoanTile(citizen, loan)];
  }

  Widget _buildLoanTile(ColonyCitizen citizen, Loan loan) {
    final isBehind = loan.missedPayments > 0;
    final colorTheme =
        isBehind
            ? AppColorThemes.error
            : (loan.fixedRate
                ? AppColorThemes.diamond
                : AppColorThemes.warning);
    final repaidFraction =
        loan.startingPrincipal > 0
            ? (1 - loan.currentPrincipal / loan.startingPrincipal).clamp(
              0.0,
              1.0,
            )
            : 0.0;
    final dueDate = DateTime.tryParse(loan.nextPaymentDue);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorTheme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_currencyFormat.format(loan.currentPrincipal)} owed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorTheme.dark,
                  ),
                ),
              ),
              Text(
                '${loan.fixedRate ? 'Fixed' : 'Variable'} '
                '${InterestRateFormat.weekly(loan.currentInterestRate)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: repaidFraction,
              minHeight: 6,
              backgroundColor: AppColors.surfaceWhite,
              color: colorTheme.dark,
            ),
          ),
          const SizedBox(height: 8),
          _buildLoanDetail(
            'Pledged payment',
            _currencyFormat.format(loan.currentPaymentAmount),
          ),
          _buildLoanDetail(
            'Next due',
            dueDate == null ? '—' : _dateFormat.format(dueDate),
          ),
          _buildLoanDetail(
            'Installments left',
            loan.remainingInstallments.toString(),
          ),
          _buildLoanDetail('Auto-pay', loan.autoPay ? 'On' : 'Off'),
          if (isBehind)
            _buildLoanDetail(
              'Missed payments',
              loan.missedPayments.toString(),
              valueColor: AppColors.errorRedDark,
            ),
          if (isBehind && !isOwner) ...[
            const SizedBox(height: 10),
            _buildBailOutButton(citizen, loan),
          ],
        ],
      ),
    );
  }

  Widget _buildBailOutButton(ColonyCitizen citizen, Loan loan) {
    return FilledButton.icon(
      onPressed: () => onBailOut(citizen, loan),
      icon: const Icon(Icons.volunteer_activism_outlined, size: 18),
      label: const Text('Bail out'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.emeraldGreenDark,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildLoanDetail(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Listings ───────────────────────────────────────────────────────────────

  List<Widget> _buildProducts(List<Product> products) {
    if (products.isEmpty) return [_buildEmptyNote('No market listings.')];
    return [for (final product in products) _buildProductTile(product)];
  }

  Widget _buildProductTile(Product product) {
    final colorTheme =
        product.isSell ? AppColorThemes.emerald : AppColorThemes.diamond;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: colorTheme.light,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              product.isSell ? 'Sell' : 'Buy',
              style: TextStyle(fontSize: 11, color: colorTheme.dark),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              product.name.isEmpty ? product.marketItem.name : product.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${product.quantity} × ${_currencyFormat.format(product.price)}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
