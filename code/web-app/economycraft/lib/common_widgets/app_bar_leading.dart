import 'package:economycraft/common_widgets/menu_frame.dart';
import 'package:flutter/material.dart';

/// The back button at the start of a screen's app bar, followed by a menu
/// button when the menu is in a drawer. Set the app bar's `leadingWidth` to
/// [widthOf] so that both fit.
class AppBarLeading extends StatelessWidget {
  final VoidCallback onBackPressed;

  const AppBarLeading({super.key, required this.onBackPressed});

  static const double _widthWithMenuButton = 104;

  /// Null, the app bar's default, when there is only a back button.
  static double? widthOf(BuildContext context) {
    return MenuFrame.openMenuOf(context) == null ? null : _widthWithMenuButton;
  }

  @override
  Widget build(BuildContext context) {
    final openMenu = MenuFrame.openMenuOf(context);
    final backButton = IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back),
      onPressed: onBackPressed,
    );
    if (openMenu == null) return backButton;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [backButton, MenuButton(onPressed: openMenu)],
    );
  }
}

/// Opens the menu drawer.
class MenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const MenuButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Open menu',
      icon: const Icon(Icons.menu),
      onPressed: onPressed,
    );
  }
}
