import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:flutter/material.dart';

/// [FutureContent] with the error state every Economy card shares.
class EconomyCardBody<T extends Object> extends StatelessWidget {
  final Future<T?> future;
  final Widget skeleton;

  /// Set when the parent decides the height, such as inside an [Expanded].
  final bool fillsHeight;
  final Widget Function(BuildContext context, T data) builder;

  const EconomyCardBody({
    super.key,
    required this.future,
    required this.builder,
    this.skeleton = const DashboardLoadingPlaceholder(height: 260),
    this.fillsHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    return FutureContent<T>(
      future: future,
      skeleton: skeleton,
      error: const DashboardEmptyState.error(),
      fillsHeight: fillsHeight,
      builder: builder,
    );
  }
}
