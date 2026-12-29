import 'package:flutter/material.dart';

/// Fades content that is about to be replaced by newer data, and stops it
/// being used until then.
class ReloadingFade extends StatelessWidget {
  static const double _reloadingOpacity = 0.5;

  final bool isReloading;
  final Widget child;

  const ReloadingFade({
    super.key,
    required this.isReloading,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: isReloading,
      child: AnimatedOpacity(
        opacity: isReloading ? _reloadingOpacity : 1,
        duration: const Duration(milliseconds: 150),
        child: child,
      ),
    );
  }
}
