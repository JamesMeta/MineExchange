import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/common_widgets/menu_frame.dart';
import 'package:economycraft/screens/inventory/view_inventory_screen.dart';
import 'package:economycraft/screens/loan/create/create_loan_screen.dart';
import 'package:economycraft/screens/loan/loan_screen.dart';
import 'package:economycraft/screens/loan/view/view_loan_screen.dart';
import 'package:economycraft/screens/login/account_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:economycraft/screens/home/home_screen.dart';
import 'package:economycraft/screens/error_screen.dart';
import 'package:economycraft/screens/login/login_screen.dart';
import 'package:economycraft/screens/login/signup_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:economycraft/screens/player_overview/player_overview_screen.dart';
import 'package:economycraft/screens/order/order_selection_screen.dart';
import 'package:economycraft/classes/order_role.dart';

import 'package:economycraft/screens/market/market_screen.dart';
import 'package:economycraft/screens/market/my_listings_screen.dart';
import 'package:economycraft/screens/player_profile/player_profile_screen.dart';
import 'package:economycraft/screens/colony_management/colony_management_screen.dart';
import 'package:economycraft/screens/server_info_screen.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/screens/out_of_date_screen.dart';

const supabaseUrl = 'https://ylgfgklcypqtbqrkhsba.supabase.co';
const supabaseKey = "sb_publishable_tcxKxITjQOaJNt6fyc0geQ_dV8ItNuf";
const appVersion = '1.4';

Future<void> main() async {
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  runApp(MyApp());
}

/// A page for a `/home` route: [screen] with the main menu around it. It opens
/// without an animation, so the menu stays still when moving between screens.
Page<void> _menuPage(GoRouterState state, Widget screen) {
  return NoTransitionPage<void>(
    key: state.pageKey,
    child: MenuFrame(location: state.matchedLocation, child: screen),
  );
}

final GoRouter _router = GoRouter(
  observers: [appRouteObserver],
  routes: <RouteBase>[
    GoRoute(path: '/', redirect: (_, __) => '/home'),
    GoRoute(
      path: '/home',
      pageBuilder: (_, state) => _menuPage(state, const MyHomePage()),
      routes: [
        GoRoute(
          path: 'colony',
          pageBuilder: (_, state) {
            final colony = state.extra;
            return _menuPage(
              state,
              ColonyManagementScreen(
                initialColony: colony is Company ? colony : null,
              ),
            );
          },
        ),
        GoRoute(
          path: 'player_overview',
          pageBuilder:
              (_, state) => _menuPage(state, const PlayerOverviewScreen()),
        ),
        GoRoute(
          path: 'loans',
          pageBuilder: (_, state) => _menuPage(state, const LoanScreen()),
          routes: [
            GoRoute(
              path: 'view',
              pageBuilder: (_, state) {
                final loan = state.extra;
                return _menuPage(
                  state,
                  ViewLoanScreen(loan: loan is Loan ? loan : null),
                );
              },
            ),
            GoRoute(
              path: 'create',
              pageBuilder:
                  (_, state) => _menuPage(state, const CreateLoanScreen()),
            ),
          ],
        ),
        GoRoute(
          path: 'inventory',
          pageBuilder:
              (_, state) => _menuPage(state, const ViewInventoryScreen()),
        ),
        GoRoute(
          path: 'orders',
          pageBuilder: (_, state) {
            return _menuPage(
              state,
              OrderSelectionScreen(
                initialRole: OrderRole.fromQueryValue(
                  state.uri.queryParameters['view'],
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: 'market',
          pageBuilder: (_, state) => _menuPage(state, const MarketScreen()),
          routes: [
            GoRoute(
              path: 'my_listings',
              pageBuilder:
                  (_, state) => _menuPage(
                    state,
                    MyListingsScreen(
                      initialShowSelling:
                          state.uri.queryParameters['view'] != 'buying',
                    ),
                  ),
            ),
          ],
        ),

        GoRoute(
          path: 'profile',
          pageBuilder:
              (_, state) => _menuPage(state, const PlayerProfileScreen()),
        ),
        GoRoute(
          path: 'server_info',
          pageBuilder: (_, state) => _menuPage(state, const ServerInfoScreen()),
        ),
      ],
      redirect: (context, state) async {
        final String version =
            await SupabaseHelper.versioning.getCurrentVersion();
        if (version != appVersion) {
          return '/out_of_date';
        }
        return null;
      },
    ),
    GoRoute(
      path: '/out_of_date',
      builder: (BuildContext context, GoRouterState state) {
        return const OutOfDateScreen();
      },
    ),
    GoRoute(
      path: '/login',
      builder: (BuildContext context, GoRouterState state) {
        return const LoginScreen();
      },
      routes: [
        GoRoute(
          path: 'signup',
          builder: (BuildContext context, GoRouterState state) {
            return const SignupScreen();
          },
          routes: [
            GoRoute(
              path: 'account_setup',
              builder: (BuildContext context, GoRouterState state) {
                return const AccountSetupScreen();
              },
            ),
          ],
        ),
      ],
    ),
  ],
  redirect: (context, state) async {
    final session = Supabase.instance.client.auth.currentSession;
    final location = state.matchedLocation;

    final isLoginRootOrSignup =
        location == '/login' || location == '/login/signup';
    final isAccountSetup = location.startsWith('/login/signup/account_setup');
    final isAnyLoginRoute = location.startsWith('/login');

    // 1. Unauthenticated user trying to access protected or account-setup routes
    if (session == null) {
      if (isAccountSetup) return '/login/signup';
      if (!isAnyLoginRoute) return '/login';
      return null; // Stay on /login or /login/signup
    }

    // 2. Authenticated user: check cached setup flag first before hitting Supabase
    final isSignupComplete =
        await SupabaseHelper.login.getCachedOrFetchSignupComplete();

    if (!isSignupComplete) {
      return isAccountSetup ? null : '/login/signup/account_setup';
    }

    // 3. Signup is complete: keep them off account_setup and /login routes
    if (isAccountSetup || isAnyLoginRoute) {
      return '/home';
    }

    return null;
  },
  errorBuilder: (context, state) => const ErrorScreen(),
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'EconomyCraft',
      routerConfig: _router,
      theme: ThemeData(fontFamily: 'Minecraft'),
    );
  }
}
