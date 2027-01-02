import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Says why an action failed, next to the button that started it.
class InlineErrorMessage extends StatelessWidget {
  final String message;

  const InlineErrorMessage({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorRedLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.errorRedSoft),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            size: 20,
            color: AppColors.errorRedDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.errorRedDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
