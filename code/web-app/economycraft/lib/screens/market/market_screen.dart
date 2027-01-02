import 'package:economycraft/classes/mixins/reload_on_return.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/product.dart';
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
  final List<Product> products;
  final Map<int, InventoryItem> inventoryByMarketItemId;

  /// The signed-in player, or 0 if that could not be loaded.
  final int playerId;

  const _MarketData({
    required this.products,
    required this.inventoryByMarketItemId,
    required this.playerId,
  });

  bool isOwnListing(Product product) =>
      product.hasOwner && product.player.id == playerId;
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
  String _searchQuery = '';

  /// `true` = viewing items being sold (`isSell == true`, Emerald Green).
  /// `false` = viewing items being bought (`isSell == false`, Diamond Blue).
  bool _showSellListings = true;
  bool _isRefreshing = false;
  bool _isOpeningNewListing = false;

  /// Whether one of this screen's own dialogs is covering it.
  bool _isDialogOpen = false;
  double? _userBalance;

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
    super.dispose();
  }

  // ── Data Loading ───────────────────────────────────────────────────────────

  /// Null if the listings or the player's inventory could not be loaded.
  /// Without the inventory, sellers would be told they own nothing.
  Future<_MarketData?> _fetchMarketData() async {
    final (products, inventory, playerId) =
        await (
          SupabaseHelper.product.getAllProducts(),
          SupabaseHelper.inventory.getUserInventory(),
          SupabaseHelper.player.getPlayerId(),
        ).wait;
    if (products == null || inventory == null) return null;

    return _MarketData(
      products: products,
      inventoryByMarketItemId: _indexInventoryByMarketItemId(inventory),
      playerId: playerId,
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

  Map<int, InventoryItem> _indexInventoryByMarketItemId(
    List<InventoryItem> items,
  ) {
    final Map<int, InventoryItem> indexed = {};
    for (final item in items) {
      if (item.marketItem.isUnknown) continue;
      final existing = indexed[item.marketItem.id];
      if (existing == null) {
        indexed[item.marketItem.id] = item;
      } else {
        indexed[item.marketItem.id] = InventoryItem(
          id: existing.id,
          createdAt: existing.createdAt,
          marketItem: existing.marketItem,
          quantity: existing.quantity + item.quantity,
          userId: existing.userId,
        );
      }
    }
    return indexed;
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
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  void _setListingMode(bool showSellListings) {
    if (_showSellListings == showSellListings) return;
    setState(() {
      _showSellListings = showSellListings;
    });
  }

  void _openListing(Product product, _MarketData marketData) {
    if (marketData.isOwnListing(product)) {
      final view = product.isSell ? 'selling' : 'buying';
      context.go('/home/market/my_listings?view=$view');
      return;
    }
    _openProductDialog(product, marketData.inventoryByMarketItemId);
  }

  void _openProductDialog(
    Product product,
    Map<int, InventoryItem> inventoryByMarketItemId,
  ) async {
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
        userInventoryItem: inventoryByMarketItemId[product.marketItem.id],
        onOutdated: _refreshData,
      );
    });

    if (response == true) {
      // Refresh the market data and user balance after a successful transaction.
      _refreshData();
    }
  }

  List<Product> _filterProducts(List<Product> allProducts) {
    return allProducts.where((product) {
      if (product.isSell != _showSellListings) return false;
      if (_searchQuery.isEmpty) return true;

      final matchesName = product.name.toLowerCase().contains(_searchQuery);
      final matchesTag = product.marketItem.minecraftTag.toLowerCase().contains(
        _searchQuery,
      );
      return matchesName || matchesTag;
    }).toList();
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
                      _showSellListings ? 'Items For Sale' : 'Items Wanted',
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
          Row(
            children: [
              Expanded(child: _buildSearchBar()),
              const SizedBox(width: 14),
              _buildModeSwitcher(),
            ],
          ),
        ],
      ),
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
      decoration: InputDecoration(
        hintText: 'Search by product name or Minecraft tag...',
        prefixIcon: Icon(Icons.search, color: _activeDark),
        suffixIcon:
            _searchQuery.isNotEmpty
                ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => _searchController.clear(),
                )
                : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MarketTheme.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: MarketTheme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: _activePrimary, width: 2),
        ),
      ),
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
            label: 'Buy Items',
            icon: Icons.sell_outlined,
            selected: _showSellListings,
            activeColor: MarketTheme.diamondBlueDark,
            activeBg: MarketTheme.diamondBlueLight,
            onTap: () => _setListingMode(true),
          ),
          const SizedBox(width: 4),
          _buildModeSegmentButton(
            label: 'Sell Items',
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
        if (marketData.products.isEmpty) {
          return _buildEmptyState(hasSearch: false);
        }

        final filteredProducts = _filterProducts(marketData.products);
        if (filteredProducts.isEmpty) {
          return _buildEmptyState(hasSearch: _searchQuery.isNotEmpty);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredProducts.length,
          itemBuilder: (context, index) {
            final product = filteredProducts[index];
            if (product.isSell) {
              return SellProductListTileWidget(
                product: product,
                isOwnListing: marketData.isOwnListing(product),
                onTap: () => _openListing(product, marketData),
              );
            }
            return BuyProductListTileWidget(
              product: product,
              userInventoryItem:
                  marketData.inventoryByMarketItemId[product.marketItem.id],
              isOwnListing: marketData.isOwnListing(product),
              onTap: () => _openListing(product, marketData),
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
                    : 'No active buy listings'),
            style: const TextStyle(fontSize: 17, color: Colors.grey),
          ),
          const SizedBox(height: 6),
          Text(
            hasSearch
                ? 'Try a different product name or Minecraft tag.'
                : 'Check back soon or switch between For Sale and Buying.',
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
                _showSellListings
                    ? 'Selling Listings (Emerald Green)'
                    : 'Buying Listings (Diamond Blue)',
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
