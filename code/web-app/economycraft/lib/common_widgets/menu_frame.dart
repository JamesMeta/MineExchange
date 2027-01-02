import 'package:economycraft/common_widgets/main_menu.dart';
import 'package:flutter/material.dart';

/// Puts the main menu around a screen: beside it on wide windows, in a drawer
/// on narrow ones.
///
/// Every `/home` route wraps its screen in one of these instead of sharing a
/// `ShellRoute`. A shell would add a second navigator, and `context.pop()` in
/// a dialog would then close the screen behind it instead of the dialog.
class MenuFrame extends StatelessWidget {
  /// The screen's route, used to highlight it in the menu.
  final String location;

  final Widget child;

  const MenuFrame({super.key, required this.location, required this.child});

  /// Below this window width the menu moves into a drawer.
  static const double _sideMenuBreakpoint = 900;

  /// Below this window width the menu beside the screen starts as an icon rail,
  /// to leave the screen more room.
  static const double _expandedMenuBreakpoint = 1200;

  /// Opens the menu drawer, or null if there is none: the menu is already
  /// beside the screen, or the screen has no frame.
  static VoidCallback? openMenuOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_MenuFrameScope>()
        ?.openMenu;
  }

  @override
  Widget build(BuildContext context) {
    final windowWidth = MediaQuery.sizeOf(context).width;
    final hasSideMenu = windowWidth >= _sideMenuBreakpoint;

    return Scaffold(
      drawer:
          hasSideMenu
              ? null
              : Drawer(
                child: SafeArea(
                  child: MainMenu(location: location, isCollapsible: false),
                ),
              ),
      // The builder's context is below the Scaffold, so it can open the drawer.
      body: Builder(
        builder:
            (context) => _MenuFrameScope(
              openMenu: hasSideMenu ? null : Scaffold.of(context).openDrawer,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasSideMenu)
                    MainMenu(
                      location: location,
                      startsCollapsed: windowWidth < _expandedMenuBreakpoint,
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
      ),
    );
  }
}

/// Lets the screen inside a [MenuFrame] show a button for the menu.
class _MenuFrameScope extends InheritedWidget {
  final VoidCallback? openMenu;

  const _MenuFrameScope({required this.openMenu, required super.child});

  @override
  bool updateShouldNotify(_MenuFrameScope oldWidget) =>
      openMenu != oldWidget.openMenu;
}
