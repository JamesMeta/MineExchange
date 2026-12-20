import 'package:economycraft/common_widgets/server_rules_info_widget.dart';
import 'package:economycraft/screens/login/widgets/account_setup/phrase_confirmation_field.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_page_card.dart';
import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:flutter/material.dart';

/// Page 2: server rules and pack information for new players.
class SetupRulesPage extends StatefulWidget {
  final String stepLabel;
  final Map<int, String> rules;
  final Map<String, String> info;
  final VoidCallback onAgreed;

  const SetupRulesPage({
    super.key,
    required this.stepLabel,
    required this.rules,
    required this.info,
    required this.onAgreed,
  });

  static const String agreementPhrase = 'I agree to the rules of the server';

  @override
  State<SetupRulesPage> createState() => _SetupRulesPageState();
}

class _SetupRulesPageState extends State<SetupRulesPage> {
  bool _hasAgreed = false;

  @override
  Widget build(BuildContext context) {
    return SetupPageCard(
      stepLabel: widget.stepLabel,
      title: 'Rules & Information',
      subtitle: 'Please read everything below before joining the server.',
      maxWidth: 820,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServerRulesInfoWidget(rules: widget.rules, info: widget.info),
          const SizedBox(height: 20),
          PhraseConfirmationField(
            requiredPhrase: SetupRulesPage.agreementPhrase,
            onMatchChanged: _handleAgreementChanged,
            onSubmitted: (_) => _handleContinue(),
          ),
          const SizedBox(height: 16),
          AuthPrimaryButton(
            label: 'Continue',
            isLoading: false,
            onPressed: _hasAgreed ? _handleContinue : null,
          ),
        ],
      ),
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  void _handleAgreementChanged(bool hasAgreed) {
    setState(() {
      _hasAgreed = hasAgreed;
    });
  }

  void _handleContinue() {
    if (!_hasAgreed) return;
    widget.onAgreed();
  }
}
