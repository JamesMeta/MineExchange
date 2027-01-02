import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Tells the player that the loan terms they picked were adjusted, and why.
class TermsNotice extends StatelessWidget {
  final String message;

  const TermsNotice({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmberLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warningAmber),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 20,
            color: AppColors.warningAmberDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
