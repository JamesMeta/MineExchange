import 'package:flutter/material.dart';

/// Tells screens when the route above them closes. Registered on the app's
/// GoRouter.
///
/// Observes every modal route, not only pages: when a page is closed with a
/// dialog open on it, only the dialog is reported as popped.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

/// Calls [onReturn] each time the screen is uncovered, however the route above
/// it was closed: `context.go`, `context.pop` or the browser's Back button.
///
/// For screens that stay loaded underneath their child routes and would
/// otherwise keep showing old data.
mixin ReloadOnReturn<T extends StatefulWidget> on State<T>
    implements RouteAware {
  /// Reload the screen's data here.
  void onReturn();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) appRouteObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => onReturn();

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}
}
