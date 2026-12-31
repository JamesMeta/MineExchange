import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/owned_colony.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/screens/home/widgets/colony_summary_card.dart';
import 'package:economycraft/screens/home/widgets/economy_metrics_card.dart';
import 'package:economycraft/screens/home/widgets/home_navigation_bar.dart';
import 'package:economycraft/screens/home/widgets/loans_summary_card.dart';
import 'package:economycraft/screens/home/widgets/networth_graph_card.dart';
import 'package:economycraft/screens/home/widgets/orders_summary_card.dart';
import 'package:economycraft/screens/home/widgets/player_summary_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The dashboard: a side navigation bar to every `/home` sub-route and a grid
/// of blocks with quick insights from each part of the app.
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage>
    with ReloadOnReturn<MyHomePage> {
  /// Below this width the navigation bar moves into a drawer.
  static const double _sideNavBreakpoint = 900;

  /// Content widths at which the grid switches from 1 → 2 → 3 columns.
  static const double _twoColumnBreakpoint = 700;
  static const double _threeColumnBreakpoint = 1100;

  static const double _maxContentWidth = 1500;
  static const double _gap = 16;

  late Future<Map<String, dynamic>?> _userDataFuture;
  late Future<List<Order>?> _buyerOrdersFuture;
  late Future<List<Order>?> _sellerOrdersFuture;
  late Future<List<Loan>?> _loansFuture;
  late Future<List<PriceVsTime>?> _networthFuture;
  late Future<OwnedColony?> _colonyFuture;
  late Future<({double interestRate, double inflation, double costMultiplier})?>
  _economyFuture;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void onReturn() => _reloadDashboard();

  @override
  Widget build(BuildContext context) {
    final useSideNav = MediaQuery.sizeOf(context).width >= _sideNavBreakpoint;

    return Scaffold(
      appBar: useSideNav ? null : _buildCompactAppBar(),
      drawer:
          useSideNav
              ? null
              : Drawer(
                child: SafeArea(
                  child: HomeNavigationBar(
                    colonyFuture: _colonyFuture,
                    isCollapsible: false,
                  ),
                ),
              ),
      body: Stack(
        children: [
          _buildBackground(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (useSideNav) HomeNavigationBar(colonyFuture: _colonyFuture),
              Expanded(child: _buildDashboard()),
            ],
          ),
        ],
      ),
    );
  }

  // ── Layout ────────────────────────────────────────────────────────────────

  AppBar _buildCompactAppBar() {
    return AppBar(
      backgroundColor: AppColors.diamondBlueLight,
      title: const Text('MineExchange'),
      centerTitle: true,
      actions: [_buildRefreshButton()],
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

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns =
                  width >= _threeColumnBreakpoint
                      ? 3
                      : width >= _twoColumnBreakpoint
                      ? 2
                      : 1;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildDashboardHeader(),
                  const SizedBox(height: _gap),
                  ..._buildBlockRows(columns),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        _buildRefreshButton(),
      ],
    );
  }

  Widget _buildRefreshButton() {
    return IconButton(
      tooltip: 'Refresh dashboard',
      icon: const Icon(Icons.refresh, color: AppColors.diamondBlueDark),
      onPressed: _reloadDashboard,
    );
  }

  /// Arranges the blocks into rows. Block sizes reflect how much each shows:
  /// the networth graph is the widest, list-style blocks are medium, and the
  /// single-figure blocks are the narrowest.
  List<Widget> _buildBlockRows(int columns) {
    final playerSummary = PlayerSummaryCard(
      userDataFuture: _userDataFuture,
      onRetry: _retryUserData,
      onViewProfile: () => context.go('/home/profile'),
    );
    final economyMetrics = EconomyMetricsCard(
      metricsFuture: _economyFuture,
      onRetry: _retryEconomyMetrics,
    );
    final networthGraph = NetworthGraphCard(
      networthFuture: _networthFuture,
      onRetry: _retryNetWorthHistory,
    );
    final colonySummary = ColonySummaryCard(
      colonyFuture: _colonyFuture,
      onRetry: _retryColony,
      onViewColony: (colony) => context.go('/home/colony', extra: colony),
    );
    final loansSummary = LoansSummaryCard(
      loansFuture: _loansFuture,
      onRetry: _retryLoans,
      onViewAllLoans: () => context.go('/home/loans'),
      onCreateLoan: () => context.go('/home/loans/create'),
      onViewLoan: (loan) => context.go('/home/loans/view', extra: loan),
    );
    final purchases = OrdersSummaryCard(
      title: 'My Purchases',
      icon: Icons.shopping_bag,
      colorTheme: AppColorThemes.diamond,
      overdueColorTheme: AppColorThemes.errorSoft,
      ordersFuture: _buyerOrdersFuture,
      onRetry: _retryBuyerOrders,
      role: OrderRole.buyer,
      emptyMessage: 'You have not placed any orders yet.',
      onViewAll:
          () => context.go('/home/orders?view=${OrderRole.buyer.queryValue}'),
    );
    final sales = OrdersSummaryCard(
      title: 'Orders To Fulfil',
      icon: Icons.local_shipping,
      colorTheme: AppColorThemes.emerald,
      ordersFuture: _sellerOrdersFuture,
      onRetry: _retrySellerOrders,
      role: OrderRole.seller,
      emptyMessage: 'No one has ordered your products yet.',
      onViewAll:
          () => context.go('/home/orders?view=${OrderRole.seller.queryValue}'),
    );

    if (columns == 1) {
      return _spaced([
        playerSummary,
        economyMetrics,
        networthGraph,
        loansSummary,
        colonySummary,
        purchases,
        sales,
      ]);
    }

    if (columns == 2) {
      return _spaced([
        _buildRow([(1, playerSummary), (1, economyMetrics)]),
        networthGraph,
        _buildRow([(1, loansSummary), (1, colonySummary)]),
        _buildRow([(1, purchases), (1, sales)]),
      ]);
    }

    return _spaced([
      _buildRow([(3, playerSummary), (2, economyMetrics)]),
      _buildRow([(2, networthGraph), (1, colonySummary)]),
      _buildRow([(1, loansSummary), (1, purchases), (1, sales)]),
    ]);
  }

  /// A horizontal row of blocks, each taking [flex] share of the width.
  Widget _buildRow(List<(int flex, Widget block)> blocks) {
    final children = <Widget>[];
    for (final (flex, block) in blocks) {
      if (children.isNotEmpty) children.add(const SizedBox(width: _gap));
      children.add(Expanded(flex: flex, child: block));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  List<Widget> _spaced(List<Widget> rows) {
    final spaced = <Widget>[];
    for (final row in rows) {
      if (spaced.isNotEmpty) spaced.add(const SizedBox(height: _gap));
      spaced.add(row);
    }
    return spaced;
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _reloadDashboard() {
    setState(_loadDashboard);
  }

  // Each block that failed to load can be retried on its own.
  void _retryUserData() {
    setState(() {
      _userDataFuture = _fetchUserData();
    });
  }

  void _retryEconomyMetrics() {
    setState(() {
      _economyFuture = _getEconomyMetrics();
    });
  }

  void _retryNetWorthHistory() {
    setState(() {
      _networthFuture = _fetchNetWorthHistory();
    });
  }

  void _retryColony() {
    setState(() {
      _colonyFuture = _fetchUserColony();
    });
  }

  void _retryLoans() {
    setState(() {
      _loansFuture = _fetchUserLoans();
    });
  }

  void _retryBuyerOrders() {
    setState(() {
      _buyerOrdersFuture = _fetchUserIsBuyerOrders();
    });
  }

  void _retrySellerOrders() {
    setState(() {
      _sellerOrdersFuture = _fetchUserIsSellerOrders();
    });
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  /// Starts every dashboard query. Each block awaits only its own future.
  void _loadDashboard() {
    _userDataFuture = _fetchUserData();
    _buyerOrdersFuture = _fetchUserIsBuyerOrders();
    _sellerOrdersFuture = _fetchUserIsSellerOrders();
    _loansFuture = _fetchUserLoans();
    _networthFuture = _fetchNetWorthHistory();
    _colonyFuture = _fetchUserColony();
    _economyFuture = _getEconomyMetrics();
  }

  Future<Map<String, dynamic>?> _fetchUserData() async {
    final response = await SupabaseHelper.player.getUserData();

    return response;
  }

  Future<List<Order>?> _fetchUserIsBuyerOrders() async {
    final response = await SupabaseHelper.order.getOrdersUserIsBuyer();
    return response;
  }

  Future<List<Order>?> _fetchUserIsSellerOrders() async {
    final response = await SupabaseHelper.order.getOrdersUserIsSeller();
    return response;
  }

  Future<List<Loan>?> _fetchUserLoans() async {
    final response = await SupabaseHelper.loan.getUsersLoans();
    return response;
  }

  Future<List<PriceVsTime>?> _fetchNetWorthHistory() async {
    return await SupabaseHelper.home.getNetworthvsTime();
  }

  Future<OwnedColony?> _fetchUserColony() async {
    final response = await SupabaseHelper.company.getUsersColony();
    return response;
  }

  Future<({double interestRate, double inflation, double costMultiplier})?>
  _getEconomyMetrics() async {
    return await SupabaseHelper.loan.getEconomyMetrics();
  }
}
