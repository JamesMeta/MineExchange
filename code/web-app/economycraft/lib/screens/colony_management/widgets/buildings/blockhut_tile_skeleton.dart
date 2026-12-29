import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Stands in for a [BlockhutGridTile] while the blockhuts load.
class BlockhutTileSkeleton extends StatelessWidget {
  const BlockhutTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const SkeletonShimmer(
        child: Column(
          children: [
            SkeletonBox(width: 88, height: 88, borderRadius: 10),
            SizedBox(height: 14),
            SkeletonBox(width: 110, height: 14),
            Spacer(),
            SkeletonBox(height: 32, borderRadius: 8),
          ],
        ),
      ),
    );
  }
}
