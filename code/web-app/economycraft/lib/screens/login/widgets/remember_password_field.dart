import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// UI-only remember password checkbox; browser storage already persists sessions.
class RememberPasswordField extends StatefulWidget {
  const RememberPasswordField({super.key});

  @override
  State<RememberPasswordField> createState() => _RememberPasswordFieldState();
}

class _RememberPasswordFieldState extends State<RememberPasswordField> {
  bool _rememberPassword = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: _toggleRememberPassword,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: _rememberPassword,
              activeColor: AppColors.emeraldGreenDark,
              onChanged: (_) => _toggleRememberPassword(),
            ),
            const Expanded(
              child: Text(
                'Remember password',
                style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleRememberPassword() {
    // Browser storage already persists session credentials; toggle is UI-only.
    setState(() {
      _rememberPassword = !_rememberPassword;
    });
  }
}
