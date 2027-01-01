import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Shown while checking which setup steps are already done, or with a retry
/// button if that check failed.
class SetupResumeCard extends StatelessWidget {
  final bool hasFailed;
  final VoidCallback onRetry;

  const SetupResumeCard({
    super.key,
    required this.hasFailed,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child:
            hasFailed
                ? LoadErrorMessage(
                  message: 'Could not load your account setup.',
                  onRetry: onRetry,
                )
                : const CircularProgressIndicator(
                  color: AppColors.emeraldGreenDark,
                ),
      ),
    );
  }
}
