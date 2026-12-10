import 'package:economycraft/screens/login/widgets/account_setup/phrase_confirmation_field.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Asks a returning player to confirm opting out of the starting loan system.
///
/// Pops `true` only after the user types [requiredPhrase].
class LoanOptOutDialogWidget extends StatefulWidget {
  const LoanOptOutDialogWidget({super.key});

  static const String requiredPhrase =
      'I understand James spent a long time building this system but I do '
      'not care and wish to not use it regardless';

  @override
  State<LoanOptOutDialogWidget> createState() => _LoanOptOutDialogWidgetState();
}

class _LoanOptOutDialogWidgetState extends State<LoanOptOutDialogWidget> {
  bool _hasConfirmed = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      icon: _buildIcon(),
      title: const Text(
        'Opt Out of Loans?',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildParagraph(
                'The loan system is not a tax or a penalty. It is intentional '
                'game design and the core system this pack is built around.',
              ),
              _buildParagraph(
                'Your starting loan is what drives the economy: it funds your '
                'first colony, gives you a reason to trade on MineExchange and '
                'ties your progress to every other player on the server.',
              ),
              _buildParagraph(
                'By opting out you are stepping outside the experience this '
                'pack was designed for. You will start with nothing and miss '
                'out on the progression the rest of the server is playing '
                'through.',
              ),
              const SizedBox(height: 8),
              PhraseConfirmationField(
                requiredPhrase: LoanOptOutDialogWidget.requiredPhrase,
                onMatchChanged: _handleConfirmationChanged,
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.emeraldGreenDark,
          ),
          child: const Text('Keep Using Loans'),
        ),
        FilledButton(
          onPressed:
              _hasConfirmed ? () => Navigator.of(context).pop(true) : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.errorRedDark,
            foregroundColor: AppColors.surfaceWhite,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Opt Out'),
        ),
      ],
    );
  }

  Widget _buildIcon() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.errorRedLight,
      ),
      child: const Icon(
        Icons.warning_amber_rounded,
        color: AppColors.errorRedDark,
        size: 26,
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          height: 1.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  void _handleConfirmationChanged(bool hasConfirmed) {
    setState(() {
      _hasConfirmed = hasConfirmed;
    });
  }
}
