import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/screens/login/widgets/auth_card_shell.dart';
import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shown when the router could not check whether the player finished account
/// setup, so it doesn't know where to send them.
class ConnectionProblemScreen extends StatefulWidget {
  const ConnectionProblemScreen({super.key});

  @override
  State<ConnectionProblemScreen> createState() =>
      _ConnectionProblemScreenState();
}

class _ConnectionProblemScreenState extends State<ConnectionProblemScreen>
    with SnackbarService {
  bool _isChecking = false;

  @override
  Widget build(BuildContext context) {
    return AuthCardShell(
      title: 'Connection problem',
      subtitle:
          'Your account could not be loaded. Check your connection and try '
          'again.',
      child: AuthPrimaryButton(
        label: 'Try again',
        isLoading: _isChecking,
        onPressed: _retry,
      ),
    );
  }

  Future<void> _retry() async {
    setState(() => _isChecking = true);
    final isSignupComplete =
        await SupabaseHelper.login.getCachedOrFetchSignupComplete();
    if (!mounted) return;
    setState(() => _isChecking = false);

    if (isSignupComplete == null) {
      showErrorSnackbar(context, 'Still no connection. Please try again.');
      return;
    }
    // The router's redirect now knows where the player belongs. Going to the
    // same address again would be ignored, so this refreshes instead.
    GoRouter.of(context).refresh();
  }
}
