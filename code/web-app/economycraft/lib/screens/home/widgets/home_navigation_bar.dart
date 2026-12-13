import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One destination in the navigation bar.
class _NavDestination {
  final String title;
  final IconData icon;
  final String route;

  const _NavDestination({
    required this.title,
    required this.icon,
    required this.route,
  });
}

/// Side navigation for the dashboard, linking to every child route of `/home`.
///
/// When [isCollapsible] is true it can shrink to an icon rail; when used inside
/// a [Drawer] on narrow screens it is always shown expanded.
class HomeNavigationBar extends StatefulWidget {
  final Future<bool> isAdminFuture;
  final Future<Company?> colonyFuture;
  final bool isCollapsible;

  const HomeNavigationBar({
    super.key,
    required this.isAdminFuture,
    required this.colonyFuture,
    this.isCollapsible = true,
  });

  @override
  State<HomeNavigationBar> createState() => _HomeNavigationBarState();
}

class _HomeNavigationBarState extends State<HomeNavigationBar>
    with SnackbarService {
  static const String _dashboardRoute = '/home';
  static const String _colonyRoute = '/home/colony';
  static const double _expandedWidth = 220;
  static const double _collapsedWidth = 72;

  static const List<_NavDestination> _destinations = [
    _NavDestination(
      title: 'Dashboard',
      icon: Icons.dashboard,
      route: _dashboardRoute,
    ),
    _NavDestination(
      title: 'Market',
      icon: Icons.storefront,
      route: '/home/market',
    ),
    _NavDestination(
      title: 'Orders',
      icon: Icons.receipt_long,
      route: '/home/orders',
    ),
    _NavDestination(
      title: 'Inventory',
      icon: Icons.inventory_2,
      route: '/home/inventory',
    ),
    _NavDestination(
      title: 'My Colony',
      icon: Icons.castle,
      route: _colonyRoute,
    ),
    _NavDestination(
      title: 'Illager Loans',
      icon: Icons.local_atm_rounded,
      route: '/home/loans',
    ),
    _NavDestination(
      title: 'Players',
      icon: Icons.groups,
      route: '/home/player_overview',
    ),
    _NavDestination(
      title: 'Profile',
      icon: Icons.person,
      route: '/home/profile',
    ),
    _NavDestination(
      title: 'Server Info',
      icon: Icons.info_outline,
      route: '/home/server_info',
    ),
  ];

  static const _NavDestination _adminDestination = _NavDestination(
    title: 'Admin',
    icon: Icons.admin_panel_settings,
    route: '/home/admin',
  );

  bool _isExpanded = true;

  bool get _showLabels => !widget.isCollapsible || _isExpanded;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _showLabels ? _expandedWidth : _collapsedWidth,
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(right: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowLight,
            blurRadius: 8,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const Divider(height: 1),
          Expanded(child: _buildDestinationList()),
          const Divider(height: 1),
          _buildLogoutItem(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        mainAxisAlignment:
            _showLabels
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
        children: [
          if (_showLabels)
            const Flexible(
              child: Text(
                'MineExchange',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.diamondBlueDark,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (widget.isCollapsible)
            IconButton(
              tooltip: _isExpanded ? 'Collapse menu' : 'Expand menu',
              icon: Icon(
                _isExpanded ? Icons.chevron_left : Icons.menu,
                color: AppColors.diamondBlueDark,
              ),
              onPressed: _toggleExpanded,
            ),
        ],
      ),
    );
  }

  // ── Destinations ──────────────────────────────────────────────────────────

  Widget _buildDestinationList() {
    return FutureBuilder<bool>(
      future: widget.isAdminFuture,
      builder: (context, snapshot) {
        final destinations = [
          ..._destinations,
          if (snapshot.data == true) _adminDestination,
        ];

        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children:
              destinations
                  .map(
                    (destination) => _NavItem(
                      title: destination.title,
                      icon: destination.icon,
                      showLabel: _showLabels,
                      isActive: destination.route == _dashboardRoute,
                      onTap: () => _onDestinationTapped(destination),
                    ),
                  )
                  .toList(),
        );
      },
    );
  }

  Widget _buildLogoutItem() {
    return _NavItem(
      title: 'Logout',
      icon: Icons.logout,
      showLabel: _showLabels,
      isActive: false,
      colorTheme: AppColorThemes.error,
      onTap: _onLogoutTapped,
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  Future<void> _onDestinationTapped(_NavDestination destination) async {
    if (destination.route != _colonyRoute) {
      context.go(destination.route);
      return;
    }

    // The colony route needs the player's colony passed as `extra`.
    final colony = await widget.colonyFuture;
    if (!mounted) return;

    if (colony == null) {
      showInfoSnackbar(context, 'You do not own a colony yet.');
      return;
    }
    context.go(_colonyRoute, extra: colony);
  }

  Future<void> _onLogoutTapped() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (_) => const ConfirmationDialogWidget(
            title: 'Logout?',
            content: 'Are you sure you want to logout?',
            confirmButtonText: 'Logout',
            cancelButtonText: 'Cancel',
          ),
    );
    if (confirmed != true) return;

    final signedOut = await SupabaseHelper.login.signOut();
    if (!mounted) return;

    if (!signedOut) {
      showErrorSnackbar(context, 'Could not log out. Please try again.');
      return;
    }
    context.go('/login');
  }
}

/// A single tappable row in the navigation bar.
class _NavItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool showLabel;
  final bool isActive;
  final AppColorTheme colorTheme;
  final VoidCallback onTap;

  const _NavItem({
    required this.title,
    required this.icon,
    required this.showLabel,
    required this.isActive,
    required this.onTap,
    this.colorTheme = AppColorThemes.diamond,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isActive ? colorTheme.dark : AppColors.textPrimary;
    final iconColor =
        colorTheme == AppColorThemes.diamond && !isActive
            ? AppColors.textSecondary
            : colorTheme.dark;

    return Tooltip(
      message: showLabel ? '' : title,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Material(
          color: isActive ? colorTheme.light : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              child: Row(
                mainAxisAlignment:
                    showLabel
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: iconColor),
                  if (showLabel) ...[
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: foreground,
                          fontWeight:
                              isActive ? FontWeight.bold : FontWeight.normal,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
