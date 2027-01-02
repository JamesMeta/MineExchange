import 'package:economycraft/common_widgets/app_bar_leading.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BaseScreenWidget extends StatelessWidget {
  final void Function()? onBackPressed;
  final Widget? child;
  final Text? appBarTitle;
  final List<Widget>? appBarActions;
  final Color? appBarBackgroundColor;

  const BaseScreenWidget({
    super.key,
    this.onBackPressed,
    this.child,
    this.appBarTitle,
    this.appBarActions,
    this.appBarBackgroundColor,
  });

  static const Color _accentTealLight = Color.fromARGB(255, 229, 255, 252);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: Stack(children: [_buildBackground(), Center(child: child)]),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Shrinks when the buttons beside it leave too little room.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child:
                  appBarTitle ??
                  const Text(
                    '',
                    style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                  ),
            ),
          ),
        ],
      ),
      centerTitle: true,
      backgroundColor: appBarBackgroundColor ?? _accentTealLight,
      actions: appBarActions,
      leadingWidth: AppBarLeading.widthOf(context),
      leading: AppBarLeading(
        onBackPressed: onBackPressed ?? () => context.pop(),
      ),
    );
  }

  Widget _buildBackground() {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(
            'assets/images/background_images/quartz_background.png',
          ),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
