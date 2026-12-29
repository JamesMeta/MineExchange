import 'package:flutter/material.dart';

/// Fades from one stage of loading to the next, such as from a skeleton to the
/// loaded content, while the height eases to fit.
///
/// Only a change of [stage] fades. Rebuilding [child] in the same stage
/// updates it in place and keeps its state.
class LoadingTransition extends StatelessWidget {
  static const Duration _duration = Duration(milliseconds: 300);

  final Object stage;

  /// Set when the parent decides the height, such as inside an [Expanded].
  final bool fillsHeight;
  final Widget child;

  const LoadingTransition({
    super.key,
    required this.stage,
    required this.child,
    this.fillsHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    final switcher = AnimatedSwitcher(
      duration: _duration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: _buildLayout,
      child: KeyedSubtree(key: ValueKey(stage), child: child),
    );
    if (fillsHeight) return switcher;

    return AnimatedSize(
      duration: _duration,
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: switcher,
    );
  }

  /// Lays the outgoing children under the current one without letting them
  /// affect the height, so it can start easing to the new height right away.
  Widget _buildLayout(Widget? currentChild, List<Widget> previousChildren) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        for (final child in previousChildren)
          Positioned(
            key: child.key,
            top: 0,
            left: 0,
            right: 0,
            bottom: fillsHeight ? 0 : null,
            child: IgnorePointer(child: child),
          ),
        // Also a Positioned, though it positions nothing, so that a child
        // keeps its state when it becomes an outgoing one.
        if (currentChild != null)
          Positioned(
            key: currentChild.key,
            child: IgnorePointer(ignoring: false, child: currentChild),
          ),
      ],
    );
  }
}
