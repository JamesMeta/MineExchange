import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Sweeps a highlight across the [SkeletonBox]es inside [child].
///
/// Everything in [child] is painted in the shimmer's colour, so card
/// backgrounds and borders belong outside it.
class SkeletonShimmer extends StatelessWidget {
  final Color baseColor;
  final Widget child;

  const SkeletonShimmer({
    super.key,
    required this.child,
    this.baseColor = AppColors.surfaceHover,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: AppColors.surfaceLight,
        child: child,
      ),
    );
  }
}
