import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Shown in place of content that could not be loaded, with a button to try
/// again.
class LoadErrorMessage extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const LoadErrorMessage({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            size: 36,
            color: AppColors.errorRedDark,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.errorRedDark),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Try again'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.diamondBlueDark,
            ),
          ),
        ],
      ),
    );
  }
}
