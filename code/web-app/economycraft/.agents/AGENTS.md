These are the rules I expect you to follow when working on the EconomyCraft project with Flutter/Dart.
1. Prioritize readability over premature optimization: Write clear, idiomatic Dart with descriptive names and shallow nesting.
2. Isolate async state and Future lifecycles and await data only in the smallest widget or handler that needs it.
3. Match existing project patterns: Inspect nearby screens, widgets, themes, and services first so new UI and logic stay consistent with the codebase.
4. Avoid deprecated APIs: Do not use deprecated Flutter or Dart methods, properties, or packages; update to current equivalents.
5. Guard BuildContext and setState() across await: Always check context.mounted (or mounted in State) after an await before using BuildContext or calling setState().
6. Keep lifecycle and widget structure consistent: Order class members predictably (fields, initState and lifecycle methods, helper methods/build, and dispose at the end), and keep setState() scoped to the smallest widget whose state changes.
7. Extract widgets and helpers cleanly: Split large or repeated UI blocks into focused StatelessWidget / StatefulWidget classes or _build... methods, using concise comments where structure needs context.
8. Organize files and dialogs predictably: Keep one primary widget per file, extract non-trivial StatefulBuilder blocks into StatefulWidget classes, and place dialog widgets in their own file inside a widgets/ directory next to where they are used (or in a shared widgets/ folder if reused).
9. Pass callbacks down; keep state local: Pass event callbacks from parent to child widgets, and keep mutable state inside the child widget that owns it to avoid unnecessary parent rebuilds.
10. Use snackbar_service.dart for snackbars: Always use the snackbar_service.dart mixin instead of writing custom snackbar helpers.
11. Separate business/data logic from UI: Keep data fetching, serialization, and backend calls in dedicated methods rather then inside widgets.
12. Use /lib/themes/app_colors.dart to pull the correct colors for UI theme.
13. Define widgets that can be used across the app in /lib/common_widgets
14. Use router APIs instead of Navigator: Navigate with context.go (and standard router helpers used in the project) rather than imperative Navigator calls, reuse existing route definitions/paths, and check context.mounted after any await before navigating.
15. Use /lib/common_widgets/confirmation_dialog_widget.dart for any simple true or false confirmation dialog.
16. This project now uses colonies to reference what is still called companies in the postgres table. There will still be alot of functions that use company instead of colony but they are functionally the same thing just from a previous version of this app.