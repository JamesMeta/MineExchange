import 'package:economycraft/common_widgets/loading_transition.dart';
import 'package:economycraft/common_widgets/reloading_fade.dart';
import 'package:flutter/material.dart';

/// Shows [future]'s data once it arrives, fading in from [skeleton]. A null
/// result counts as a failure and shows [error].
///
/// While new data loads after a refresh, the old data stays up faded so the
/// page doesn't jump.
class FutureContent<T extends Object> extends StatelessWidget {
  final Future<T?> future;

  /// Shown during the first load. Shaped like the content, so little moves
  /// when that takes its place.
  final Widget skeleton;
  final Widget error;

  /// Set when the parent decides the height, such as inside an [Expanded].
  final bool fillsHeight;
  final Widget Function(BuildContext context, T data) builder;

  const FutureContent({
    super.key,
    required this.future,
    required this.skeleton,
    required this.error,
    required this.builder,
    this.fillsHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: future,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final (stage, child) = switch (data) {
          null when isLoading => (_LoadStage.loading, skeleton),
          null => (_LoadStage.failed, error),
          _ => (
            _LoadStage.loaded,
            ReloadingFade(
              isReloading: isLoading,
              child: builder(context, data),
            ),
          ),
        };
        return LoadingTransition(
          stage: stage,
          fillsHeight: fillsHeight,
          child: child,
        );
      },
    );
  }
}

enum _LoadStage { loading, failed, loaded }
