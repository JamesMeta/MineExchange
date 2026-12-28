import 'package:economycraft/screens/home/widgets/dashboard_empty_state.dart';
import 'package:economycraft/screens/home/widgets/dashboard_loading_placeholder.dart';
import 'package:flutter/material.dart';

/// Shows [future]'s data once it arrives, with the loading and error states
/// every Economy card shares. A null result counts as an error.
///
/// While new data loads after a refresh or range change, the old data stays
/// up faded so the page doesn't jump.
class EconomyCardBody<T extends Object> extends StatelessWidget {
  static const double _reloadingOpacity = 0.5;

  final Future<T?> future;
  final double loadingHeight;
  final Widget Function(BuildContext context, T data) builder;

  const EconomyCardBody({
    super.key,
    required this.future,
    required this.builder,
    this.loadingHeight = 260,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T?>(
      future: future,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        if (data == null) {
          return isLoading
              ? DashboardLoadingPlaceholder(height: loadingHeight)
              : const DashboardEmptyState.error();
        }
        return AnimatedOpacity(
          opacity: isLoading ? _reloadingOpacity : 1,
          duration: const Duration(milliseconds: 150),
          child: builder(context, data),
        );
      },
    );
  }
}
