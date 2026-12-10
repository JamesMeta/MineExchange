import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Shared primary submit button for authentication screens.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;

  /// Passing null disables the button.
  final VoidCallback? onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.emeraldGreenDark,
          foregroundColor: AppColors.surfaceWhite,
          disabledBackgroundColor: AppColors.emeraldGreenBorder,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 2,
        ),
        child:
            isLoading
                ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.surfaceWhite,
                  ),
                )
                : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
      ),
    );
  }
}
