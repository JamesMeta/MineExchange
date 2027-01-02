import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Reloads the browser page, which starts the app again.
class ReloadPageButton extends StatelessWidget {
  const ReloadPageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthPrimaryButton(
      label: 'Reload',
      isLoading: false,
      onPressed: () => web.window.location.reload(),
    );
  }
}
