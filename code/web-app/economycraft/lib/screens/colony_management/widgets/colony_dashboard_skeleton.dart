import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_box.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_dashboard.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Stands in for [ColonyDashboard] while the colony itself loads: the nav,
/// and the top of the Overview.
class ColonyDashboardSkeleton extends StatelessWidget {
  const ColonyDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ColonyDashboard.maxContentWidth,
          ),
          // Scrollable only so a short window cuts it off instead of
          // overflowing.
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return constraints.maxWidth >=
                        ColonyDashboard.wideLayoutBreakpoint
                    ? _buildWideBody()
                    : _buildNarrowBody();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWideBody() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: ColonyDashboard.sideNavWidth,
          child: _buildCard(
            const ListSkeleton(rowCount: 8, rowHeight: 51, avatarSize: 22),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(child: _buildOverview()),
      ],
    );
  }

  Widget _buildNarrowBody() {
    return Column(
      children: [
        _buildCard(const SkeletonBox(height: 36, borderRadius: 10)),
        const SizedBox(height: 16),
        _buildOverview(),
      ],
    );
  }

  Widget _buildOverview() {
    return Column(
      children: [
        _buildCard(
          const ListSkeleton(
            rowCount: 1,
            rowHeight: 106,
            avatarSize: 76,
            hasSubtitle: true,
          ),
        ),
        const SizedBox(height: 20),
        _buildCard(const ListSkeleton(rowCount: 5, rowHeight: 52)),
      ],
    );
  }

  Widget _buildCard(Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SkeletonShimmer(child: child),
    );
  }
}
