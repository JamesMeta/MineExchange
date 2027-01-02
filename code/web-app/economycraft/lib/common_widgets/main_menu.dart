import 'dart:async';

import 'package:economycraft/classes/menu_counters.dart';
import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One destination in the navigation bar.
class _MenuDestination {
  final String title;
  final IconData icon;
  final String route;

  const _MenuDestination({
    required this.title,
    required this.icon,
    required this.route,
  });
}

/// A count shown on a destination, and what it means.
typedef _Counter = ({int count, String description});

/// The player's choice to expand (true) or collapse (false) the menu, shared
/// by every screen's menu. Null until they choose.
final ValueNotifier<bool?> menuExpandedChoice = ValueNotifier(null);

/// The menu shown around every screen by `MenuFrame`, linking to the main
/// child routes of `/home`.
///
/// When [isCollapsible] is true it can shrink to an icon rail; inside a
/// [Drawer] on narrow screens it is always shown expanded.
class MainMenu extends StatefulWidget {
  /// The current route, whose destination is highlighted.
  final String location;
  final bool isCollapsible;

  /// Whether to show the icon rail until the player chooses otherwise.
  final bool startsCollapsed;

  const MainMenu({
    super.key,
    required this.location,
    this.isCollapsible = true,
    this.startsCollapsed = false,
  });

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu>
    with SnackbarService, ReloadOnReturn<MainMenu> {
  static const String _dashboardRoute = '/home';
  static const String _ordersRoute = '/home/orders';
  static const String _loansRoute = '/home/loans';
  static const double _expandedWidth = 220;
  static const double _collapsedWidth = 72;
  static const double _minWidthForLabels = 140;

  static const List<_MenuDestination> _destinations = [
    _MenuDestination(
      title: 'Dashboard',
      icon: Icons.dashboard,
      route: _dashboardRoute,
    ),
    _MenuDestination(
      title: 'My Colony',
      icon: Icons.castle,
      route: '/home/colony',
    ),
    _MenuDestination(
      title: 'Market',
      icon: Icons.storefront,
      route: '/home/market',
    ),
    _MenuDestination(
      title: 'Orders',
      icon: Icons.receipt_long,
      route: _ordersRoute,
    ),
    _MenuDestination(
      title: 'Inventory',
      icon: Icons.inventory_2,
      route: '/home/inventory',
    ),
    _MenuDestination(
      title: 'Illager Loans',
      icon: Icons.local_atm_rounded,
      route: _loansRoute,
    ),
    _MenuDestination(
      title: 'Players',
      icon: Icons.groups,
      route: '/home/player_overview',
    ),
    _MenuDestination(
      title: 'Profile',
      icon: Icons.person,
      route: '/home/profile',
    ),
    _MenuDestination(
      title: 'Server Info',
      icon: Icons.info_outline,
      route: '/home/server_info',
    ),
  ];

  bool get _isExpanded =>
      !widget.isCollapsible ||
      (menuExpandedChoice.value ?? !widget.startsCollapsed);

  @override
  void initState() {
    super.initState();
    menuExpandedChoice.addListener(_onSharedStateChanged);
    menuCounters.addListener(_onSharedStateChanged);
    unawaited(menuCounters.refresh());
  }

  @override
  void onReturn() => unawaited(menuCounters.refresh());

  @override
  void dispose() {
    menuExpandedChoice.removeListener(_onSharedStateChanged);
    menuCounters.removeListener(_onSharedStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _isExpanded ? _expandedWidth : _collapsedWidth,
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          // While the menu widens, labels wait until there is room for them.
          final showLabels =
              _isExpanded && constraints.maxWidth >= _minWidthForLabels;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(showLabels),
              const Divider(height: 1),
              Expanded(child: _buildDestinationList(showLabels)),
              const Divider(height: 1),
              _buildLogoutItem(showLabels),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader(bool showLabels) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: showLabels ? 12 : 8,
        vertical: 14,
      ),
      child: Row(
        mainAxisAlignment:
            showLabels
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
        children: [
          if (showLabels)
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

  Widget _buildDestinationList(bool showLabels) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children:
          _destinations
              .map(
                (destination) => _MenuItem(
                  title: destination.title,
                  icon: destination.icon,
                  showLabel: showLabels,
                  isActive: _isActive(destination),
                  counter: _counterFor(destination),
                  onTap: () => _onDestinationTapped(destination),
                ),
              )
              .toList(),
    );
  }

  /// Pages below a destination, such as a loan's details, highlight it too.
  bool _isActive(_MenuDestination destination) {
    final route = destination.route;
    if (widget.location == route) return true;
    // Every route is below the dashboard's.
    return route != _dashboardRoute && widget.location.startsWith('$route/');
  }

  /// What needs attention on [destination], or null if nothing does or it is
  /// not known.
  _Counter? _counterFor(_MenuDestination destination) {
    final (count, one, many) = switch (destination.route) {
      _ordersRoute => (
        menuCounters.ordersToDeliver,
        'order to deliver',
        'orders to deliver',
      ),
      _loansRoute => (
        menuCounters.loansBehind,
        'loan with missed payments',
        'loans with missed payments',
      ),
      _ => (null, '', ''),
    };
    if (count == null || count == 0) return null;
    return (count: count, description: '$count ${count == 1 ? one : many}');
  }

  Widget _buildLogoutItem(bool showLabels) {
    return _MenuItem(
      title: 'Logout',
      icon: Icons.logout,
      showLabel: showLabels,
      isActive: false,
      colorTheme: AppColorThemes.error,
      onTap: _onLogoutTapped,
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _onSharedStateChanged() => setState(() {});

  void _toggleExpanded() {
    menuExpandedChoice.value = !_isExpanded;
  }

  void _onDestinationTapped(_MenuDestination destination) {
    // This screen may stay loaded under the next one, so it would still have
    // its drawer open when the player returns. Does nothing without a drawer.
    Scaffold.of(context).closeDrawer();
    context.go(destination.route);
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
    if (signedOut) menuCounters.clear();
    if (!mounted) return;

    if (!signedOut) {
      showErrorSnackbar(context, 'Could not log out. Please try again.');
      return;
    }
    context.go('/login');
  }
}

/// A single tappable row in the navigation bar.
class _MenuItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool showLabel;
  final bool isActive;
  final _Counter? counter;
  final AppColorTheme colorTheme;
  final VoidCallback onTap;

  const _MenuItem({
    required this.title,
    required this.icon,
    required this.showLabel,
    required this.isActive,
    required this.onTap,
    this.counter,
    this.colorTheme = AppColorThemes.diamond,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isActive ? colorTheme.dark : AppColors.textPrimary;
    final iconColor =
        colorTheme == AppColorThemes.diamond && !isActive
            ? AppColors.textSecondary
            : colorTheme.dark;
    final counter = this.counter;

    return Tooltip(
      message: [
        if (!showLabel) title,
        if (counter != null) counter.description,
      ].join(': '),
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
                  Badge.count(
                    count: counter?.count ?? 0,
                    isLabelVisible: counter != null,
                    backgroundColor: AppColors.errorRedDark,
                    child: Icon(icon, size: 22, color: iconColor),
                  ),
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
