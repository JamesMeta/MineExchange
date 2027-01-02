import 'package:economycraft/classes/listing_details_controller.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/player_stock.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/classes/sellable_stock.dart';
import 'package:economycraft/common_widgets/inline_error_message.dart';
import 'package:economycraft/screens/market/widgets/buy_listing_cost_card.dart';
import 'package:economycraft/screens/market/widgets/listing_details_fields.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/screens/market/widgets/sellable_stock_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class _MarketItemInsights {
  final double? lastSoldPrice;
  final double? lowestListedPrice;

  /// Whether [lowestListedPrice] failed to load.
  final bool lowestPriceFailed;

  const _MarketItemInsights({
    required this.lastSoldPrice,
    required this.lowestListedPrice,
    required this.lowestPriceFailed,
  });
}

class NewProductListingDialog extends StatefulWidget {
  /// Resolves to null if the items could not be loaded.
  final Future<List<MarketItem>?> validMarketItems;
  final bool initialIsSell;

  /// Filled in when the form opens. The player can still change them.
  final MarketItem? initialMarketItem;

  /// Lowered to what the player can still sell once that is loaded.
  final int? initialQuantity;

  const NewProductListingDialog({
    super.key,
    required this.validMarketItems,
    this.initialIsSell = true,
    this.initialMarketItem,
    this.initialQuantity,
  });

  @override
  State<NewProductListingDialog> createState() =>
      _NewProductListingDialogState();
}

class _NewProductListingDialogState extends State<NewProductListingDialog>
    with SnackbarService {
  final TextEditingController _itemSearchController = TextEditingController();
  final ListingDetailsController _details = ListingDetailsController();

  /// The items to pick from, sorted by name.
  late final Future<List<MarketItem>?> _marketItemsFuture;

  late bool _isSell;
  String _itemSearchQuery = '';
  MarketItem? _selectedMarketItem;
  bool _isSearchingItems = true;
  Future<List<PriceVsTime>>? _priceHistoryFuture;
  Future<_MarketItemInsights>? _itemInsightsFuture;

  /// What the player can sell. Null while loading, or if that failed.
  PlayerStock? _stock;
  bool _stockFailed = false;

  bool _isSubmitting = false;

  String? _marketItemError;
  String? _submitError;

  Color get _activePrimary => MarketTheme.primary(_isSell);
  Color get _activeLight => MarketTheme.light(_isSell);
  Color get _activeDark => MarketTheme.dark(_isSell);

  /// What the player can sell of the selected item, if both are known.
  SellableStock? get _selectedStock {
    final item = _selectedMarketItem;
    return item == null ? null : _stock?.forItem(item.id);
  }

  /// A sell listing can't be checked until the player's stock is loaded.
  bool get _canSubmit => !_isSubmitting && (!_isSell || _stock != null);

  @override
  void initState() {
    super.initState();
    _isSell = widget.initialIsSell;
    _marketItemsFuture = _loadSortedMarketItems();
    final initialMarketItem = widget.initialMarketItem;
    if (initialMarketItem != null) _setMarketItem(initialMarketItem);
    final initialQuantity = widget.initialQuantity;
    if (initialQuantity != null) {
      _details.quantityField.text = '$initialQuantity';
    }
    _itemSearchController.addListener(_onItemSearchChanged);
    _loadStock();
  }

  @override
  void dispose() {
    _itemSearchController.dispose();
    _details.dispose();
    super.dispose();
  }

  // ── Data Queries ───────────────────────────────────────────────────────────

  Future<List<MarketItem>?> _loadSortedMarketItems() async {
    final items = await widget.validMarketItems;
    if (items == null) return null;
    return [...items]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<void> _loadStock() async {
    if (_stockFailed) setState(() => _stockFailed = false);
    final stock = await PlayerStock.load(countsListings: true);
    if (!mounted) return;
    setState(() {
      _stock = stock;
      _stockFailed = stock == null;
      _limitInitialQuantity();
    });
  }

  /// Lowers the quantity the form was opened with to what can still be sold,
  /// unless the player has changed it.
  void _limitInitialQuantity() {
    final initialQuantity = widget.initialQuantity;
    final stock = _selectedStock;
    if (initialQuantity == null || stock == null || !_isSell) return;
    if (_selectedMarketItem?.id != widget.initialMarketItem?.id) return;
    if (_details.quantityField.text != '$initialQuantity') return;
    if (stock.available >= initialQuantity) return;
    _details.quantityField.text =
        stock.available > 0 ? '${stock.available}' : '';
  }

  Future<List<PriceVsTime>> _fetchMarketItemPriceHistory(
    int marketItemId,
  ) async {
    final response = await SupabaseHelper.inventory.getMarketItemPriceHistory(
      marketItemId,
    );
    return response ?? [];
  }

  Future<_MarketItemInsights> _fetchItemInsights(
    MarketItem item,
    Future<List<PriceVsTime>> priceHistoryFuture,
  ) async {
    final (history, lowest) =
        await (
          priceHistoryFuture,
          SupabaseHelper.product.getLowestSellPrice(item.id),
        ).wait;

    return _MarketItemInsights(
      lastSoldPrice: history.isNotEmpty ? history.last.price : null,
      lowestListedPrice: lowest?.price,
      lowestPriceFailed: lowest == null,
    );
  }

  // ── Actions & Validation ───────────────────────────────────────────────────

  void _onItemSearchChanged() {
    setState(() {
      _itemSearchQuery = _itemSearchController.text.trim().toLowerCase();
    });
  }

  void _selectMarketItem(MarketItem item) {
    setState(() => _setMarketItem(item));
  }

  void _setListingType({required bool isSell}) {
    setState(() {
      _isSell = isSell;
      // Only selling is limited by what the player has
      _details.quantityError = null;
    });
  }

  /// Selects [item] and starts loading its prices.
  void _setMarketItem(MarketItem item) {
    final priceHistoryFuture = _fetchMarketItemPriceHistory(item.id);
    _selectedMarketItem = item;
    _isSearchingItems = false;
    _marketItemError = null;
    _details.quantityError = null;
    _priceHistoryFuture = priceHistoryFuture;
    _itemInsightsFuture = _fetchItemInsights(item, priceHistoryFuture);
    if (_details.name.isEmpty) {
      _details.nameField.text = item.name;
      _details.nameError = null;
    }
  }

  bool _validateInputs() {
    var hasValidDetails = false;
    setState(() {
      _marketItemError =
          _selectedMarketItem == null ? 'Please select a market item.' : null;
      hasValidDetails = _details.validate(
        availableQuantity: _isSell ? _selectedStock?.available : null,
      );
    });

    return _marketItemError == null && hasValidDetails;
  }

  Future<void> _handleSubmit() async {
    if (!_canSubmit) return;
    if (!_validateInputs()) return;

    final selectedItem = _selectedMarketItem!;
    final name = _details.name;
    final description = _details.description;
    final price = _details.price!;
    final quantity = _details.quantity!;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final isCreated = await _createNewProductListing(
      name,
      description,
      price,
      quantity,
      selectedItem.id,
      _isSell,
    );
    if (!mounted) return;

    if (isCreated) {
      showSuccessSnackbar(
        context,
        'Created ${_isSell ? 'sell' : 'buy'} listing for "$name"!',
      );
      context.pop(true);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _submitError = 'Could not create the listing. Please try again.';
    });
  }

  Future<bool> _createNewProductListing(
    String name,
    String description,
    double price,
    int quantity,
    int marketItemId,
    bool isSell,
  ) async {
    final response = await SupabaseHelper.product.addProductToMarket(
      name: name,
      description: description,
      price: price,
      quantity: quantity,
      marketItemId: marketItemId,
      isSell: isSell,
    );
    return response ?? false;
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 820),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildListingTypeSection(),
                      const SizedBox(height: 20),
                      _buildMarketItemSection(),
                      if (_selectedMarketItem != null) ...[
                        const SizedBox(height: 16),
                        _buildSelectedMarketItemInsights(),
                      ],
                      const SizedBox(height: 20),
                      _buildListingDetailsSection(),
                    ],
                  ),
                ),
              ),
              if (_submitError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: InlineErrorMessage(message: _submitError!),
                ),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header & Footer ────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: _activeLight,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
        border: Border(
          bottom: BorderSide(color: _activePrimary.withValues(alpha: 0.45)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _activePrimary),
            ),
            child: Icon(
              _isSell ? Icons.sell_outlined : Icons.shopping_bag_outlined,
              color: _activeDark,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create New Market Listing',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: MarketTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isSell
                      ? 'Selling Mode • Offer an item for players to buy'
                      : 'Buying Mode • Request an item for players to sell',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _activeDark,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            color: MarketTheme.textDark,
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        border: Border(top: BorderSide(color: _activeLight, width: 1.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey[700],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: _canSubmit ? _handleSubmit : null,
            icon:
                _isSubmitting
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                    : Icon(
                      _isSell
                          ? Icons.sell_outlined
                          : Icons.shopping_bag_outlined,
                      size: 18,
                    ),
            label: Text(
              _isSubmitting
                  ? 'Creating...'
                  : (_isSell ? 'Post Sell Listing' : 'Post Buy Listing'),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _activeDark,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[600],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  // ── Listing Type (`isSell`) Section ────────────────────────────────────────

  Widget _buildListingTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. Listing Type *',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: MarketTheme.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildListingTypeCard(
                title: 'Sell Item',
                subtitle: 'Players buy this item from you',
                icon: Icons.sell_outlined,
                selected: _isSell,
                primaryColor: MarketTheme.diamondBlue,
                lightColor: MarketTheme.diamondBlueLight,
                darkColor: MarketTheme.diamondBlueDark,
                onTap: () => _setListingType(isSell: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildListingTypeCard(
                title: 'Buy Item',
                subtitle: 'Players sell this item to you',
                icon: Icons.shopping_bag_outlined,
                selected: !_isSell,
                primaryColor: MarketTheme.emeraldGreen,
                lightColor: MarketTheme.emeraldGreenLight,
                darkColor: MarketTheme.emeraldGreenDark,
                onTap: () => _setListingType(isSell: false),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildListingTypeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required Color primaryColor,
    required Color lightColor,
    required Color darkColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: _isSubmitting ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? lightColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? primaryColor : MarketTheme.borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected ? darkColor : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : Colors.grey[600],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: selected ? darkColor : MarketTheme.textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_circle, color: darkColor, size: 18),
          ],
        ),
      ),
    );
  }

  // ── Market Item Search & Selection ─────────────────────────────────────────

  Widget _buildMarketItemSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '2. Select Market Item *',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: MarketTheme.textDark,
              ),
            ),
            if (_selectedMarketItem != null && !_isSearchingItems)
              TextButton.icon(
                onPressed:
                    _isSubmitting
                        ? null
                        : () => setState(() => _isSearchingItems = true),
                icon: const Icon(Icons.swap_horiz, size: 16),
                label: const Text('Change Item'),
                style: TextButton.styleFrom(
                  foregroundColor: _activeDark,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_selectedMarketItem != null) ...[
          _buildSelectedMarketItemCard(_selectedMarketItem!),
          if (_isSearchingItems) const SizedBox(height: 12),
        ],
        if (_isSearchingItems || _selectedMarketItem == null)
          _buildMarketItemSearchBox(),
        if (_marketItemError != null) ...[
          const SizedBox(height: 6),
          Text(
            _marketItemError!,
            style: TextStyle(fontSize: 12, color: Colors.red[700]),
          ),
        ],
      ],
    );
  }

  Widget _buildSelectedMarketItemCard(MarketItem item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _activeLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _activePrimary),
      ),
      child: Row(
        children: [
          MarketProductAvatar(
            imageUrl: item.avatarUrl,
            backgroundColor: Colors.white,
            size: 54,
            borderRadius: 10,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: MarketTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                MarketTagBadge(
                  tag: item.minecraftTag,
                  backgroundColor: Colors.white,
                  textColor: _activeDark,
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle, color: _activeDark, size: 22),
        ],
      ),
    );
  }

  Widget _buildMarketItemSearchBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 250, 250, 250),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              _marketItemError != null ? Colors.red : MarketTheme.borderColor,
        ),
      ),
      child: Column(
        children: [
          TextField(
            controller: _itemSearchController,
            enabled: !_isSubmitting,
            decoration: InputDecoration(
              hintText: 'Search by item name or Minecraft tag...',
              prefixIcon: Icon(Icons.search, color: _activeDark),
              suffixIcon:
                  _itemSearchQuery.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _itemSearchController.clear(),
                      )
                      : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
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
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 180,
            child: FutureBuilder<List<MarketItem>?>(
              future: _marketItemsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildMarketItemsShimmer();
                }
                final allItems = snapshot.data;
                if (allItems == null) {
                  return Center(
                    child: Text(
                      'Could not load the items. Close this window and try '
                      'again.',
                      style: TextStyle(fontSize: 13, color: Colors.red[700]),
                    ),
                  );
                }

                final filtered =
                    allItems.where((item) {
                      if (_itemSearchQuery.isEmpty) return true;
                      return item.name.toLowerCase().contains(
                            _itemSearchQuery,
                          ) ||
                          item.minecraftTag.toLowerCase().contains(
                            _itemSearchQuery,
                          );
                    }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      allItems.isEmpty
                          ? 'No valid market items available.'
                          : 'No market items match "$_itemSearchQuery".',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final isSelected = _selectedMarketItem?.id == item.id;
                    return Material(
                      color: isSelected ? _activeLight : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap:
                            _isSubmitting
                                ? null
                                : () => _selectMarketItem(item),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color:
                                  isSelected
                                      ? _activePrimary
                                      : MarketTheme.borderColor,
                            ),
                          ),
                          child: Row(
                            children: [
                              MarketProductAvatar(
                                imageUrl: item.avatarUrl,
                                backgroundColor: _activeLight,
                                size: 40,
                                borderRadius: 8,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: MarketTheme.textDark,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.minecraftTag,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey[600],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.chevron_right,
                                color:
                                    isSelected ? _activeDark : Colors.grey[400],
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarketItemsShimmer() {
    return ListView.separated(
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder:
          (_, __) => Shimmer.fromColors(
            baseColor: Colors.grey[200]!,
            highlightColor: Colors.grey[50]!,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
    );
  }

  // ── Selected Item Insights (Prices + Price History Chart) ──────────────────

  Widget _buildSelectedMarketItemInsights() {
    final item = _selectedMarketItem!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<_MarketItemInsights>(
          key: ValueKey(item.id),
          future: _itemInsightsFuture,
          builder: (context, snapshot) {
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting;
            final insights = snapshot.data;

            return Row(
              children: [
                Expanded(
                  child: _buildPriceStatCard(
                    label: 'Last Sold Price',
                    icon: Icons.history,
                    isLoading: isLoading,
                    price: insights?.lastSoldPrice,
                    emptyText: 'No recent sales',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildPriceStatCard(
                    label: 'Lowest Listed Price',
                    icon: Icons.trending_down,
                    isLoading: isLoading,
                    price: insights?.lowestListedPrice,
                    emptyText:
                        insights?.lowestPriceFailed == true
                            ? 'Could not load'
                            : 'No active listings',
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        MarketPriceHistoryChart(
          marketItem: item,
          accentColor: _activePrimary,
          priceHistoryFuture: _priceHistoryFuture,
        ),
      ],
    );
  }

  Widget _buildPriceStatCard({
    required String label,
    required IconData icon,
    required bool isLoading,
    required double? price,
    required String emptyText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MarketTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _activeLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: _activeDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                if (isLoading)
                  Shimmer.fromColors(
                    baseColor: Colors.grey[200]!,
                    highlightColor: Colors.grey[50]!,
                    child: Container(
                      width: 72,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  )
                else
                  Text(
                    price != null ? formatMarketCurrency(price) : emptyText,
                    style: TextStyle(
                      fontSize: price != null ? 15 : 12,
                      fontWeight: FontWeight.bold,
                      color: price != null ? _activeDark : Colors.grey[500],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Listing Details Form ───────────────────────────────────────────────────

  Widget _buildListingDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '3. Listing Details',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: MarketTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        if (_isSell && (_selectedMarketItem != null || _stockFailed)) ...[
          SellableStockCard(
            stock: _selectedStock,
            hasError: _stockFailed,
            onRetry: _loadStock,
          ),
          const SizedBox(height: 14),
        ],
        ListingDetailsFields(
          controller: _details,
          accentColor: _activePrimary,
          isEnabled: !_isSubmitting,
        ),
        if (!_isSell) ...[
          const SizedBox(height: 14),
          BuyListingCostCard(
            details: _details,
            loadBalance: SupabaseHelper.player.getUserBalance,
          ),
        ],
      ],
    );
  }
}
