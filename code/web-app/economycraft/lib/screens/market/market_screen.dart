import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/classes/market_sort.dart';
import 'package:economycraft/classes/market_tax_rates.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/player_stock.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/common_widgets/screen_central_body.dart';
import 'package:economycraft/screens/market/widgets/buy_product_dialog_widget.dart';
import 'package:economycraft/screens/market/widgets/buy_product_list_tile_widget.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/screens/market/widgets/new_product_listing_dialog.dart';
import 'package:economycraft/screens/market/widgets/sell_product_dialog_widget.dart';
import 'package:economycraft/screens/market/widgets/sell_product_list_tile_widget.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class _MarketData {
  /// Newest first.
  final List<MarketListing> listings;

  /// What the player can sell to wanted listings.
  final PlayerStock stock;

  const _MarketData({required this.listings, required this.stock});
}

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen>
    with SnackbarService, ReloadOnReturn<MarketScreen> {
  late Future<_MarketData?> _marketDataFuture;
  late Future<double?> _balanceFuture;
  late Future<List<MarketItem>?> _validMarketItemsFuture;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  MarketSort _sort = MarketSort.newest;

  /// `true` = For Sale listings (`isSell == true`, Diamond Blue).
  /// `false` = Wanted listings (`isSell == false`, Emerald Green).
  bool _showSellListings = true;
  bool _isRefreshing = false;
  bool _isOpeningNewListing = false;

  /// Whether one of this screen's own dialogs is covering it.
  bool _isDialogOpen = false;
  double? _userBalance;

  String get _modeName => _showSellListings ? 'For Sale' : 'Wanted';
  Color get _activePrimary => MarketTheme.primary(_showSellListings);
  Color get _activeLight => MarketTheme.light(_showSellListings);
  Color get _activeDark => MarketTheme.dark(_showSellListings);

  @override
  void initState() {
    super.initState();
    _marketDataFuture = _fetchMarketData();
    _balanceFuture = _fetchUserBalance();
    _validMarketItemsFuture = _fetchValidMarketItems();
    _searchController.addListener(_onSearchChanged);
  }

  /// Coming back from My Listings, where the player may have changed what is on
  /// the market. Closing a dialog also counts as returning, but those reload by
  /// themselves when something changed.
  @override
  void onReturn() {
    if (!_isDialogOpen) _refreshData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Data Loading ───────────────────────────────────────────────────────────

  /// Null if the listings or what the player can sell could not be loaded.
  /// Without the latter, sellers would be told they own nothing. Missing tax
  /// rates or usual prices are only left out of the listings.
  Future<_MarketData?> _fetchMarketData() async {
    final (products, stock, playerId, taxRates, usualPrices) =
        await (
          SupabaseHelper.product.getAllProducts(),
          PlayerStock.load(countsListings: false),
          SupabaseHelper.player.getPlayerId(),
          MarketTaxRates.load(),
          SupabaseHelper.inventory.getUsualPrices(),
        ).wait;
    if (products == null || stock == null) return null;

    MarketListing toListing(Product product) {
      final isOwn = product.hasOwner && product.player.id == playerId;
      final canOrder = product.canBeOrdered && !isOwn;
      return MarketListing(
        product: product,
        isOwn: isOwn,
        taxRates: canOrder ? taxRates?.forListing(product) : null,
        usualPrice: usualPrices?[product.marketItem.id],
      );
    }

    return _MarketData(
      listings: products.map(toListing).toList(),
      stock: stock,
    );
  }

  Future<double?> _fetchUserBalance() async {
    final balance = await SupabaseHelper.player.getUserBalance();
    if (mounted) {
      setState(() {
        _userBalance = balance;
      });
    }
    return balance;
  }

  Future<List<MarketItem>?> _fetchValidMarketItems() async {
    final response = await SupabaseHelper.inventory.getMarketItems();
    return response;
  }

  Future<void> _refreshData() async {
    if (_isRefreshing) return;

    final marketFuture = _fetchMarketData();
    final balanceFuture = _fetchUserBalance();

    setState(() {
      _isRefreshing = true;
      _marketDataFuture = marketFuture;
      _balanceFuture = balanceFuture;
    });

    try {
      await Future.wait([marketFuture, balanceFuture]);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<T?> _showMarketDialog<T>(WidgetBuilder builder) async {
    _isDialogOpen = true;
    try {
      return await showDialog<T>(context: context, builder: builder);
    } finally {
      _isDialogOpen = false;
    }
  }

  Future<void> _onAddListingPressed() async {
    if (_isOpeningNewListing) return;
    _isOpeningNewListing = true;

    // Load the items again if they failed to load earlier.
    _validMarketItemsFuture = _validMarketItemsFuture.then(
      (items) async => items ?? await _fetchValidMarketItems(),
    );

    try {
      final created = await _showMarketDialog<bool>(
        (context) => NewProductListingDialog(
          validMarketItems: _validMarketItemsFuture,
          initialIsSell: _showSellListings,
        ),
      );

      if (!mounted) return;
      if (created == true) {
        _refreshData();
      }
    } finally {
      _isOpeningNewListing = false;
    }
  }

  void _showHowItWorksDialog() {
    _showMarketDialog<void>((context) {
      return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline, color: _activeDark),
            const SizedBox(width: 10),
            const Text('How the Market Works'),
          ],
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHowItWorksSection(
                  title: 'Overview',
                  body:
                      'The market is a semi-real-time, automatic marketplace '
                      'where users and AI players can post listings to buy or sell items. '
                      'When an order is placed to buy or sell an item, the system creates '
                      'an Order that can be viewed on the Orders screen.\n\n'
                      'If automatic order fulfillment is enabled, an order can be fulfilled '
                      'automatically within 30 seconds of being placed, provided both sides '
                      'of the deal can complete their part. If the seller has disabled '
                      'automatic order fulfillment, they have 2 days to fulfill the order.',
                ),
                const SizedBox(height: 18),
                _buildHowItWorksSection(
                  title: 'For Users and AI Players',
                  body:
                      'Users and bots can set their prices however they choose, but prices '
                      'should remain realistic for the item and current market conditions. '
                      'Check the going rate for an item, then adjust your price based on '
                      'how quickly you want to sell it.\n\n'
                      'There is no guarantee that an item will sell. In general, setting a '
                      'price below the market rate will cause an item to sell much faster '
                      'than setting a price above the market rate.',
                ),
                const SizedBox(height: 18),
                _buildHowItWorksSection(
                  title: 'For Colony Owners',
                  body:
                      'This is the marketplace where your citizens buy and sell goods. How '
                      'well citizens can trade depends heavily on how you manage the colony\'s '
                      'foreign policy.\n\n'
                      'A low reputation can severely reduce your citizens\' ability to sell '
                      'goods. Increasing the visibility of your colony can improve your '
                      'citizens\' ability to move goods.\n\n'
                      'An item\'s displayed price is determined by the price set by the buyer '
                      'or seller, plus the sales tax you set and any tariffs you or another '
                      'colony has placed against you. High sales taxes or tariffs can '
                      'significantly reduce commerce.',
                ),
              ],
            ),
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(foregroundColor: _activeDark),
            child: const Text('Close'),
          ),
        ],
      );
    });
  }

  Widget _buildHowItWorksSection({
    required String title,
    required String body,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _activeDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: const TextStyle(
            fontSize: 14,
            height: 1.45,
            color: MarketTheme.textDark,
          ),
        ),
      ],
    );
  }

  void _onSearchChanged() {
    // Also called when only the cursor moves
    final query = _searchController.text.trim().toLowerCase();
    if (query == _searchQuery) return;
    setState(() => _searchQuery = query);
    _scrollToTop();
  }

  void _setSort(MarketSort sort) {
    if (_sort == sort) return;
    setState(() => _sort = sort);
    _scrollToTop();
  }

  /// For when other listings are shown. A reload keeps the position.
  void _scrollToTop() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _setListingMode(bool showSellListings) {
    if (_showSellListings == showSellListings) return;
    setState(() {
      _showSellListings = showSellListings;
    });
    _scrollToTop();
  }

  void _openListing(MarketListing listing, PlayerStock stock) {
    final product = listing.product;
    if (listing.isOwn) {
      final view = product.isSell ? 'selling' : 'buying';
      context.go('/home/market/my_listings?view=$view');
      return;
    }
    _openProductDialog(product, stock);
  }

  void _openProductDialog(Product product, PlayerStock stock) async {
    if (!product.canBeOrdered) {
      showWarningSnackbar(
        context,
        product.hasOwner
            ? 'This listing has no item, so it can\'t be ordered.'
            : 'This listing has no owner, so it can\'t be ordered.',
      );
      return;
    }

    final response = await _showMarketDialog<bool>((context) {
      if (product.isSell) {
        return SellProductDialogWidget(
          product: product,
          userBalance: _userBalance,
          userBalanceFuture: _balanceFuture,
          onOutdated: _refreshData,
        );
      }
      return BuyProductDialogWidget(
        product: product,
        stock: stock.forItem(product.marketItem.id),
        onOutdated: _refreshData,
      );
    });

    if (response == true) {
      // Refresh the market data and user balance after a successful transaction.
      _refreshData();
    }
  }

  /// The listings of the current mode that match the search, sorted.
  List<MarketListing> _visibleListings(List<MarketListing> listings) {
    final matching = listings.where(
      (listing) =>
          listing.product.isSell == _showSellListings &&
          listing.matches(_searchQuery),
    );
    return _sort.apply(matching.toList());
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;

    return BaseScreenWidget(
      appBarTitle: const Text(
        'Market',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      appBarBackgroundColor: _activeLight,
      appBarActions: [
        _buildHowItWorksAppBarButton(),
        _buildMyListingsAppBarButton(),
        _buildNewListingAppBarButton(),
      ],
      child: ScreenCentralBody(
        screenWidth: screenWidth * 0.78,
        screenHeight: screenHeight * 0.85,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _activePrimary.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(child: _buildListingContent()),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksAppBarButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TextButton.icon(
        onPressed: _showHowItWorksDialog,
        icon: const Icon(Icons.info_outline, size: 18),
        label: const Text('How It Works'),
        style: TextButton.styleFrom(
          foregroundColor: _activeDark,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildMyListingsAppBarButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TextButton.icon(
        onPressed: () => context.go('/home/market/my_listings'),
        icon: const Icon(Icons.list_alt, size: 18),
        label: const Text('My Listings'),
        style: TextButton.styleFrom(
          foregroundColor: _activeDark,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildNewListingAppBarButton() {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: ElevatedButton.icon(
        onPressed: _onAddListingPressed,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('New Listing'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _activeDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
      ),
    );
  }
  // ── Card Header ────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MarketTheme.headerBg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(14),
        ),
        border: Border(bottom: BorderSide(color: _activePrimary, width: 2.5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildModeHeaderIcon(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _modeName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: MarketTheme.textDark,
                      ),
                    ),
                    Text(
                      _showSellListings
                          ? 'Browse items players are currently selling'
                          : 'Browse requests from players looking to buy items',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildBalanceDisplay(),
            ],
          ),
          const SizedBox(height: 16),
          _buildControls(),
        ],
      ),
    );
  }

  /// The search bar, sorting and mode switch. The search bar gets its own row
  /// when there is little room.
  Widget _buildControls() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 720;
        final sortField = _buildSortField();
        return Column(
          children: [
            if (isNarrow) ...[_buildSearchBar(), const SizedBox(height: 12)],
            Row(
              children: [
                if (isNarrow)
                  Expanded(child: sortField)
                else ...[
                  Expanded(child: _buildSearchBar()),
                  const SizedBox(width: 14),
                  SizedBox(width: 190, child: sortField),
                ],
                const SizedBox(width: 14),
                _buildModeSwitcher(),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildModeHeaderIcon() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: _activeLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _activePrimary.withValues(alpha: 0.6)),
      ),
      child: Icon(
        _showSellListings
            ? Icons.storefront_outlined
            : Icons.shopping_bag_outlined,
        color: _activeDark,
        size: 24,
      ),
    );
  }

  Widget _buildBalanceDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _activePrimary.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 18,
            color: _activeDark,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your Balance',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
              FutureBuilder<double?>(
                future: _balanceFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        width: 72,
                        height: 16,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }
                  final balance = snapshot.data;
                  if (balance == null) {
                    return const Text(
                      'Unavailable',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    );
                  }
                  return Text(
                    formatMarketCurrency(balance),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _activeDark,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: _inputDecoration(icon: Icons.search).copyWith(
        hintText: 'Search by title, item name or Minecraft tag...',
        suffixIcon:
            _searchQuery.isNotEmpty
                ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => _searchController.clear(),
                )
                : null,
      ),
    );
  }

  Widget _buildSortField() {
    return DropdownButtonFormField<MarketSort>(
      value: _sort,
      isExpanded: true,
      decoration: _inputDecoration(icon: Icons.sort),
      items: [
        for (final sort in MarketSort.values)
          DropdownMenuItem(
            value: sort,
            child: Text(sort.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (sort) {
        if (sort != null) _setSort(sort);
      },
    );
  }

  InputDecoration _inputDecoration({required IconData icon}) {
    OutlineInputBorder border(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      prefixIcon: Icon(icon, color: _activeDark),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: border(MarketTheme.borderColor),
      enabledBorder: border(MarketTheme.borderColor),
      focusedBorder: border(_activePrimary, width: 2),
    );
  }

  Widget _buildModeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MarketTheme.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildModeSegmentButton(
            label: 'For Sale',
            icon: Icons.sell_outlined,
            selected: _showSellListings,
            activeColor: MarketTheme.diamondBlueDark,
            activeBg: MarketTheme.diamondBlueLight,
            onTap: () => _setListingMode(true),
          ),
          const SizedBox(width: 4),
          _buildModeSegmentButton(
            label: 'Wanted',
            icon: Icons.shopping_bag_outlined,
            selected: !_showSellListings,
            activeColor: MarketTheme.emeraldGreenDark,
            activeBg: MarketTheme.emeraldGreenLight,
            onTap: () => _setListingMode(false),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSegmentButton({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required Color activeBg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : Colors.grey[700],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Listing Content ────────────────────────────────────────────────────────

  Widget _buildListingContent() {
    return FutureContent<_MarketData>(
      future: _marketDataFuture,
      fillsHeight: true,
      skeleton: _buildLoadingShimmer(),
      error: Center(
        child: LoadErrorMessage(
          message: 'Could not load the market.',
          onRetry: _refreshData,
        ),
      ),
      builder: (context, marketData) {
        final listings = _visibleListings(marketData.listings);
        if (listings.isEmpty) {
          return _buildEmptyState(hasSearch: _searchQuery.isNotEmpty);
        }

        final stock = marketData.stock;
        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: listings.length,
          itemBuilder: (context, index) {
            final listing = listings[index];
            if (listing.product.isSell) {
              return SellProductListTileWidget(
                listing: listing,
                onTap: () => _openListing(listing, stock),
              );
            }
            return BuyProductListTileWidget(
              listing: listing,
              stock: stock.forItem(listing.product.marketItem.id),
              onTap: () => _openListing(listing, stock),
            );
          },
        );
      },
    );
  }

  Widget _buildLoadingShimmer() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          LinearProgressIndicator(
            minHeight: 3,
            backgroundColor: _activeLight,
            valueColor: AlwaysStoppedAnimation<Color>(_activePrimary),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder:
                  (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Shimmer.fromColors(
                      baseColor: Colors.grey[200]!,
                      highlightColor: Colors.grey[50]!,
                      child: Container(
                        height: 98,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: MarketTheme.borderColor),
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool hasSearch}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasSearch
                ? Icons.search_off
                : (_showSellListings
                    ? Icons.storefront_outlined
                    : Icons.shopping_bag_outlined),
            color: Colors.grey[400],
            size: 58,
          ),
          const SizedBox(height: 14),
          Text(
            hasSearch
                ? 'No listings match "$_searchQuery"'
                : (_showSellListings
                    ? 'No items currently for sale'
                    : 'No items currently wanted'),
            style: const TextStyle(fontSize: 17, color: Colors.grey),
          ),
          const SizedBox(height: 6),
          Text(
            hasSearch
                ? 'Try a different title, item name or Minecraft tag.'
                : 'Check back soon or switch between For Sale and Wanted.',
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  // ── Footer ─────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: _activeLight, width: 1.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: _activePrimary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_modeName listings',
                style: TextStyle(
                  color: Colors.grey[700],
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: _isRefreshing ? null : _refreshData,
            icon:
                _isRefreshing
                    ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(_activeDark),
                      ),
                    )
                    : Icon(Icons.refresh, size: 18, color: _activeDark),
            label: Text(
              _isRefreshing ? 'Refreshing...' : 'Refresh',
              style: TextStyle(color: _activeDark),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }
}
