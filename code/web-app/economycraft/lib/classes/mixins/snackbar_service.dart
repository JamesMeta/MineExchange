import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

mixin SnackbarService {
  void showSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    showInfoSnackbar(context, message, duration: duration, action: action);
  }

  void showInfoSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    _showStyledSnackbar(
      context,
      message,
      backgroundColor: MarketTheme.diamondBlueDark,
      duration: duration,
      action: action,
    );
  }

  void showErrorSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    _showStyledSnackbar(
      context,
      message,
      backgroundColor: Colors.red.shade700,
      duration: duration,
      action: action,
    );
  }

  void showSuccessSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    _showStyledSnackbar(
      context,
      message,
      backgroundColor: MarketTheme.emeraldGreenDark,
      duration: duration,
      action: action,
    );
  }

  void showWarningSnackbar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    _showStyledSnackbar(
      context,
      message,
      backgroundColor: MarketTheme.warningAmberLight,
      textColor: MarketTheme.textDark,
      actionTextColor: MarketTheme.textDark,
      duration: duration,
      action: action,
    );
  }

  void showActionSnackbar(
    BuildContext context,
    String message, {
    required String actionLabel,
    required VoidCallback onAction,
    Duration duration = const Duration(seconds: 4),
    Color backgroundColor = MarketTheme.diamondBlueDark,
  }) {
    _showStyledSnackbar(
      context,
      message,
      backgroundColor: backgroundColor,
      duration: duration,
      action: SnackBarAction(
        label: actionLabel,
        textColor: Colors.white,
        onPressed: onAction,
      ),
    );
  }

  void showCustomSnackbar(
    BuildContext context,
    String message, {
    required Color backgroundColor,
    Color textColor = Colors.white,
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
    SnackBarBehavior behavior = SnackBarBehavior.floating,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: textColor)),
        backgroundColor: backgroundColor,
        duration: duration,
        action: action,
        behavior: behavior,
      ),
    );
  }

  void _showStyledSnackbar(
    BuildContext context,
    String message, {
    required Color backgroundColor,
    Color textColor = Colors.white,
    Color actionTextColor = Colors.white,
    required Duration duration,
    SnackBarAction? action,
  }) {
    showCustomSnackbar(
      context,
      message,
      backgroundColor: backgroundColor,
      textColor: textColor,
      duration: duration,
      action:
          action == null
              ? null
              : SnackBarAction(
                label: action.label,
                textColor: actionTextColor,
                onPressed: action.onPressed,
              ),
    );
  }
}
