import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/owned_colony.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_dashboard.dart';
import 'package:economycraft/screens/colony_management/widgets/colony_dashboard_skeleton.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Management screen for the colony the signed-in player owns. Loads the
/// colony and hands it to [ColonyDashboard]; each section loads its own data.
class ColonyManagementScreen extends StatefulWidget {
  /// The colony passed in by the router, if any. Lost on a browser refresh,
  /// in which case the colony is fetched instead.
  final Company? initialColony;

  const ColonyManagementScreen({super.key, this.initialColony});

  @override
  State<ColonyManagementScreen> createState() => _ColonyManagementScreenState();
}

class _ColonyManagementScreenState extends State<ColonyManagementScreen> {
  late Future<OwnedColony?> _colonyFuture;

  @override
  void initState() {
    super.initState();
    final initialColony = widget.initialColony;
    _colonyFuture =
        initialColony != null
            // Synchronous so the skeleton doesn't flash up for a frame.
            ? SynchronousFuture((colony: initialColony))
            : _fetchUserColony();
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreenWidget(
      appBarTitle: const Text(
        'Colony Management',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      child: FutureContent<OwnedColony>(
        future: _colonyFuture,
        skeleton: const ColonyDashboardSkeleton(),
        error: Center(
          child: _buildMessage(
            icon: Icons.error_outline,
            iconColor: AppColors.errorRedDark,
            message: 'Could not load your colony.',
            canRetry: true,
          ),
        ),
        fillsHeight: true,
        builder: (context, owned) {
          final colony = owned.colony;
          if (colony == null) {
            return Center(
              child: _buildMessage(
                icon: Icons.castle_outlined,
                iconColor: AppColors.textSecondary,
                message: 'You do not own a colony yet.',
              ),
            );
          }
          return ColonyDashboard(
            initialColony: colony,
            // One passed in is as old as the dashboard it came from.
            refreshOnOpen: widget.initialColony != null,
          );
        },
      ),
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  /// A message in place of the dashboard, with a way home and, if [canRetry],
  /// a button to load the colony again.
  Widget _buildMessage({
    required IconData icon,
    required Color iconColor,
    required String message,
    bool canRetry = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 50, color: iconColor),
        const SizedBox(height: 15),
        Text(
          message,
          style: const TextStyle(fontSize: 20, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 15),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton.icon(
              onPressed: () => context.go('/home'),
              icon: const Icon(Icons.home_outlined, size: 22),
              label: const Text('Back to home'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.diamondBlueDark,
              ),
            ),
            if (canRetry) ...[
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh, size: 22),
                label: const Text('Try again'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.diamondBlueDark,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  Future<OwnedColony?> _fetchUserColony() {
    return SupabaseHelper.company.getUsersColony();
  }

  void _retry() {
    setState(() {
      _colonyFuture = _fetchUserColony();
    });
  }
}
