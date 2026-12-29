import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:flutter/material.dart';

/// Stands in for a dialog's fields while what they need loads: one block per
/// height in [blockHeights].
class FormSkeleton extends StatelessWidget {
  final List<double> blockHeights;

  const FormSkeleton({super.key, required this.blockHeights});

  @override
  Widget build(BuildContext context) {
    // Scrollable only so a short window cuts it off instead of overflowing.
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: SkeletonShimmer(
        child: Column(
          spacing: 10,
          children: [
            for (final height in blockHeights)
              SkeletonBox(height: height, borderRadius: 10),
          ],
        ),
      ),
    );
  }
}
