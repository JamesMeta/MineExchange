import 'package:economycraft/classes/modals/company.dart';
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
  late Future<Company?> _colonyFuture;

  @override
  void initState() {
    super.initState();
    final initialColony = widget.initialColony;
    _colonyFuture =
        initialColony != null
            // Synchronous so the skeleton doesn't flash up for a frame.
            ? SynchronousFuture(initialColony)
            : _fetchUserColony();
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreenWidget(
      appBarTitle: const Text(
        'Colony Management',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      child: FutureContent<Company>(
        future: _colonyFuture,
        skeleton: const ColonyDashboardSkeleton(),
        error: Center(child: _buildNoColony()),
        fillsHeight: true,
        builder:
            (context, colony) => ColonyDashboard(
              initialColony: colony,
              // One passed in is as old as the dashboard it came from.
              refreshOnOpen: widget.initialColony != null,
            ),
      ),
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  /// getUsersColony returns null both when the player owns no colony and
  /// when the request fails, so this offers a retry as well as a way home.
  Widget _buildNoColony() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline,
          size: 50,
          color: AppColors.errorRedDark,
        ),
        const SizedBox(height: 15),
        const Text(
          'Could not load your colony.',
          style: TextStyle(fontSize: 20, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 5),
        const Text(
          'You may not own a colony yet.',
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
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
        ),
      ],
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  Future<Company?> _fetchUserColony() {
    return SupabaseHelper.company.getUsersColony();
  }

  void _retry() {
    setState(() {
      _colonyFuture = _fetchUserColony();
    });
  }
}
