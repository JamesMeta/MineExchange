import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The colors for exports and imports, kept the same in every trade chart
/// and table.
class TradeColors {
  TradeColors._();

  static const Color exports = AppColors.diamondBlueDark;
  static const Color imports = AppColors.warningAmberDark;
  static const Color balance = AppColors.textPrimary;
}
