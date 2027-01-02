# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

EconomyCraft (branded in the UI as **MineExchange**) is a Flutter **web-only** app that acts as the economy/market companion for a Minecraft modpack server (BisRope modpacks). Players trade items, run colonies, hold shares and take loans. All data lives in Supabase; there is no app-specific backend in this folder. Sibling folders under `code/` hold the rest of the system: `cron-jobs/` and `web-server/` (Python) and `game-linking-code/` (KubeJS / ComputerCraft scripts that link the game to Supabase).

## Commands

```powershell
flutter pub get
flutter run -d chrome          # debug.bat does clean + pub get + this
flutter build web --release --pwa-strategy=none   # build.bat does clean + pub get + this
flutter analyze                # lints: package:flutter_lints/flutter.yaml
flutter analyze lib/screens/login   # analyze a subset
dart format lib
flutter test                   # skips the files marked @TestOn('browser'); list new ones in .github/workflows/dart.yml
flutter test --platform chrome test/signed_out_test.dart   # a browser test
flutter test test/loan_calculator_test.dart --plain-name "<test name>"   # single test
```

The app is web-only: services import `package:web` and use `window.localStorage`, so it will not compile for mobile/desktop targets.

## Architecture

- **Entry & routing (`lib/main.dart`)**: initializes Supabase (showing `StartupErrorApp` if that fails), logs uncaught errors, and holds the single `GoRouter`. Nearly every screen is a child route of `/home`; auth screens live under `/login` (`/login/signup`, `/login/signup/account_setup`). Two redirect layers:
  - Global redirect: no session → `/login`; signed in but account setup incomplete → `/login/signup/account_setup`; setup complete → kept off `/login*` routes; setup check failed (`null`) → `/connection_problem`, which returns the player to where they were going.
  - `/home` redirect: `AppVersionCheck` (`lib/services/app_version_check.dart`) compares `appVersion` (`lib/app_version.dart`) with the `app_version` table, at most every 5 minutes, and sends stale clients to `/out_of_date`. A failed check lets the player in. Bump `appVersion` together with the DB row when releasing.
- **Main menu (`lib/common_widgets/menu_frame.dart`)**: every `/home` route builds its page with `_menuPage(...)` in `main.dart`, which puts the menu around the screen. Don't replace it with a `ShellRoute`: with a second navigator, `context.pop()` in a dialog closes the screen behind it. Screens with their own app bar use `AppBarLeading`, so narrow windows get a menu button.
- **Data layer (`lib/services/`)**: `SupabaseHelper` exposes one static singleton per domain module in `services/modules/` (`login`, `player`, `company`, `loan`, `inventory`, `order`, `product`, `storage`, `home`, `versioning`). Unused code lives in `legacy/` folders (`screens/legacy`, `common_widgets/legacy`, `classes/legacy`, `services/modules/legacy`, which holds `admin`, `share` and `wallet`); don't build on it. UI code calls e.g. `SupabaseHelper.loan.createLoan(...)`; modules talk to Supabase directly and generally catch errors, log via `dart:developer`, and return `null`/`false` rather than throwing. Inserts must chain `.select()` if the result is checked (Supabase v2 returns `null` otherwise).
- **Login & account setup (`services/modules/supabase_login.dart`)**: sign in/up, new player row creation, account setup writes (Minecraft username, notifications, setup-complete flag) and the joined-player list live here, not in `SupabasePlayer`.
- **Browser cache**: `SupabaseLogin` caches per-user flags in `window.localStorage` (keys suffixed with the Supabase auth user id), e.g. `signup_complete_<id>` used by the router redirect, and `account_setup_progress_<id>` used to resume the multi-page account setup flow.
- **Models (`lib/classes/`)**: `classes/modals/` holds the DB row models (spelled "modals"); other files in `classes/` are view/aggregate models. `classes/mixins/snackbar_service.dart` is the snackbar mixin.
- **Screens (`lib/screens/<feature>/`)**: each feature folder has its screen plus a `widgets/` folder for that feature's widgets and dialogs. Most screens wrap content in `common_widgets/base_screen_widget.dart` (app bar + quartz background); auth screens use `screens/login/widgets/auth_card_shell.dart`.
- **Theme**: `lib/themes/app_colors.dart` (`AppColors`, `AppColorThemes`) with a Minecraft-inspired palette and the custom `Minecraft` font declared in `pubspec.yaml`. Some older market code still uses `MarketTheme` from `screens/market/widgets/market_shared_widgets.dart`.
- **Assets**: every image must be listed individually under `flutter: assets:` in `pubspec.yaml`.
- **Supabase Schema**: the database schema for the supabase server can be found in `/schema/supabase.sql`. Database functions are in `/schema/functions/functions.sql`, grouped by status (many are deprecated or broken, so check its index first).

## Coding rules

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
17. You can read and review code from SupabaseHelper.dart modules but do not edit any, or write and new code in these files without my express permission to do so.
18. Mark anything that requires my attention with a `// TODO:` comment so my IDE lists it: placeholder backend calls waiting on a SupabaseHelper module function (`// TODO: Connect backend - ` followed by the exact table, columns, filters and return value needed), features left as stubs (e.g. `// TODO: Notifications - ...`), and any decision or follow-up I need to make. Put the comment at the exact spot in the code that needs the change, and mention every new TODO in your reply.
