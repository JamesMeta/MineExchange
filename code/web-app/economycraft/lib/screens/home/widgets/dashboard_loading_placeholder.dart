import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Shimmering placeholder shown inside a dashboard block while its data loads.
class DashboardLoadingPlaceholder extends StatelessWidget {
  final double height;

  const DashboardLoadingPlaceholder({super.key, this.height = 80});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceMuted,
      highlightColor: AppColors.surfaceLight,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
