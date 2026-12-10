import 'package:economycraft/classes/starting_loan_option.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/screens/login/widgets/account_setup/loan_opt_out_dialog_widget.dart';
import 'package:economycraft/screens/login/widgets/account_setup/loan_option_card.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_page_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Page 5: choose a starting loan.
///
/// New players always see the "no loan" option. Returning players only see it
/// after confirming through [LoanOptOutDialogWidget].
class SetupLoanPage extends StatefulWidget {
  final String stepLabel;
  final String description;
  final List<StartingLoanOption> loanOptions;
  final bool hasPlayedBefore;
  final ValueChanged<StartingLoanOption> onLoanSelected;

  const SetupLoanPage({
    super.key,
    required this.stepLabel,
    required this.description,
    required this.loanOptions,
    required this.hasPlayedBefore,
    required this.onLoanSelected,
  });

  static const double _cardWidth = 250;
  static const double _cardSpacing = 16;

  static const Map<String, AppColorTheme> _loanColorThemes = {
    'basic': AppColorThemes.emerald,
    'intermediate': AppColorThemes.diamond,
    'advanced': AppColorThemes.warning,
    'none': AppColorThemes.error,
  };

  @override
  State<SetupLoanPage> createState() => _SetupLoanPageState();
}

class _SetupLoanPageState extends State<SetupLoanPage> {
  bool _hasOptedOut = false;
  bool _isSelecting = false;

  bool get _showNoLoanOption => !widget.hasPlayedBefore || _hasOptedOut;

  @override
  Widget build(BuildContext context) {
    return SetupPageCard(
      stepLabel: widget.stepLabel,
      title: 'Choose Your Starting Loan',
      subtitle: 'Your loan funds your colony and decides what you start with.',
      maxWidth: 1140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          _buildLoanCards(),
          if (widget.hasPlayedBefore && !_hasOptedOut) ...[
            const SizedBox(height: 16),
            _buildOptOutButton(),
          ],
        ],
      ),
    );
  }

  /// Lays the cards out in centered rows. Each row is as tall as its tallest
  /// card so every card in a row is the same size.
  Widget _buildLoanCards() {
    final visibleOptions =
        widget.loanOptions
            .where((option) => !option.isNoLoan || _showNoLoanOption)
            .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        const slotWidth = SetupLoanPage._cardWidth + SetupLoanPage._cardSpacing;
        final cardsPerRow =
            ((constraints.maxWidth + SetupLoanPage._cardSpacing) ~/ slotWidth)
                .clamp(1, visibleOptions.length);

        final rows = <List<StartingLoanOption>>[
          for (
            var start = 0;
            start < visibleOptions.length;
            start += cardsPerRow
          )
            visibleOptions.sublist(
              start,
              (start + cardsPerRow).clamp(0, visibleOptions.length),
            ),
        ];

        return Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: SetupLoanPage._cardSpacing),
              _buildCardRow(rows[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCardRow(List<StartingLoanOption> options) {
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: SetupLoanPage._cardSpacing),
            SizedBox(
              width: SetupLoanPage._cardWidth,
              child: _buildLoanCard(options[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoanCard(StartingLoanOption option) {
    return LoanOptionCard(
      option: option,
      colorTheme:
          SetupLoanPage._loanColorThemes[option.key] ?? AppColorThemes.diamond,
      onSelected: _isSelecting ? null : () => _handleSelect(option),
    );
  }

  Widget _buildOptOutButton() {
    return Center(
      child: TextButton(
        onPressed: _isSelecting ? null : _handleOptOut,
        style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
        child: const Text(
          'I wish to not participate in this mechanic',
          style: TextStyle(fontSize: 11),
        ),
      ),
    );
  }

  Future<void> _handleOptOut() async {
    final hasConfirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const LoanOptOutDialogWidget(),
    );

    if (!mounted || hasConfirmed != true) return;
    setState(() {
      _hasOptedOut = true;
    });
  }

  Future<void> _handleSelect(StartingLoanOption option) async {
    setState(() {
      _isSelecting = true;
    });

    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _buildConfirmationDialog(option),
    );

    if (!mounted) return;
    setState(() {
      _isSelecting = false;
    });

    if (isConfirmed == true) {
      widget.onLoanSelected(option);
    }
  }

  /// First-time players picking "no loan" get a gentle explanation of what
  /// loans are for. Returning players already went through the stricter
  /// [LoanOptOutDialogWidget], so they get the plain confirmation.
  ConfirmationDialogWidget _buildConfirmationDialog(StartingLoanOption option) {
    if (option.isNoLoan && !widget.hasPlayedBefore) {
      return const ConfirmationDialogWidget(
        title: 'Play Without a Loan?',
        content:
            'Loans are how most settlers get started on this server. They '
            'fund your first buildings, give you a reason to trade on '
            'MineExchange and tie your colony into the server\'s economy.\n\n'
            'Without one you will start with no money and none of the starter '
            'huts the loan options include, so your early game will be slower. '
            'That is perfectly fine if you would rather build up on your own. '
            'This choice is final.',
        confirmButtonText: 'Play Without a Loan',
        cancelButtonText: 'See Loan Options',
      );
    }

    final content =
        option.isNoLoan
            ? 'You will start without a loan or any starting items. '
                'This choice is final.'
            : 'You will take out a ${option.principal.toStringAsFixed(0)} '
                'loan over ${option.durationWeeks} weeks and receive '
                '${option.startingItems.length} starting item types. '
                'This choice is final.';

    return ConfirmationDialogWidget(
      title: 'Choose the ${option.title}?',
      content: content,
      confirmButtonText: 'Confirm',
      cancelButtonText: 'Go Back',
    );
  }
}
