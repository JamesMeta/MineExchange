import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A rounded block standing in for content that is still loading. Put it
/// inside a [SkeletonShimmer], which gives it its colour and movement.
class SkeletonBox extends StatelessWidget {
  /// Null fills the width available.
  final double? width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
