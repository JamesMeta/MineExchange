import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

class _MarketItemInsights {
  final double? lastSoldPrice;
  final double? lowestListedPrice;

  /// Whether the listings to find [lowestListedPrice] in failed to load.
  final bool listingsFailed;

  const _MarketItemInsights({
    required this.lastSoldPrice,
    required this.lowestListedPrice,
    required this.listingsFailed,
  });
}

class NewProductListingDialog extends StatefulWidget {
  /// Resolves to null if the items could not be loaded.
  final Future<List<MarketItem>?> validMarketItems;
  final bool initialIsSell;

  const NewProductListingDialog({
    super.key,
    required this.validMarketItems,
    this.initialIsSell = true,
  });

  @override
  State<NewProductListingDialog> createState() =>
      _NewProductListingDialogState();
}

class _NewProductListingDialogState extends State<NewProductListingDialog> {
  final TextEditingController _itemSearchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();

  late bool _isSell;
  String _itemSearchQuery = '';
  MarketItem? _selectedMarketItem;
  bool _isSearchingItems = true;
  Future<List<PriceVsTime>>? _priceHistoryFuture;
  Future<_MarketItemInsights>? _itemInsightsFuture;

  bool _isSubmitting = false;

  String? _marketItemError;
  String? _nameError;
  String? _priceError;
  String? _quantityError;

  Color get _activePrimary => MarketTheme.primary(_isSell);
  Color get _activeLight => MarketTheme.light(_isSell);
  Color get _activeDark => MarketTheme.dark(_isSell);

  @override
  void initState() {
    super.initState();
    _isSell = widget.initialIsSell;
    _itemSearchController.addListener(_onItemSearchChanged);
  }

  @override
  void dispose() {
    _itemSearchController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  // ── Data Queries ───────────────────────────────────────────────────────────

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
    final results = await Future.wait([
      priceHistoryFuture,
      SupabaseHelper.product.getAllProducts(),
    ]);

    final history = results[0] as List<PriceVsTime>;
    final allProducts = results[1] as List<Product>?;

    final double? lastSoldPrice =
        history.isNotEmpty ? history.last.price : null;

    double? lowestListedPrice;
    for (final product in allProducts ?? const <Product>[]) {
      if (product.marketItem.id == item.id &&
          product.canBeOrdered &&
          product.isSell &&
          product.quantity > 0) {
        if (lowestListedPrice == null || product.price < lowestListedPrice) {
          lowestListedPrice = product.price;
        }
      }
    }

    return _MarketItemInsights(
      lastSoldPrice: lastSoldPrice,
      lowestListedPrice: lowestListedPrice,
      listingsFailed: allProducts == null,
    );
  }

  // ── Actions & Validation ───────────────────────────────────────────────────

  void _onItemSearchChanged() {
    setState(() {
      _itemSearchQuery = _itemSearchController.text.trim().toLowerCase();
    });
  }

  void _selectMarketItem(MarketItem item) {
    final priceHistoryFuture = _fetchMarketItemPriceHistory(item.id);
    setState(() {
      _selectedMarketItem = item;
      _isSearchingItems = false;
      _marketItemError = null;
      _priceHistoryFuture = priceHistoryFuture;
      _itemInsightsFuture = _fetchItemInsights(item, priceHistoryFuture);
      if (_nameController.text.trim().isEmpty) {
        _nameController.text = item.name;
        _nameError = null;
      }
    });
  }

  bool _validateInputs() {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final quantity = int.tryParse(_quantityController.text.trim());

    setState(() {
      _marketItemError =
          _selectedMarketItem == null ? 'Please select a market item.' : null;
      _nameError = name.isEmpty ? 'Listing name is required.' : null;
      _priceError =
          (price == null || !price.isFinite || price <= 0)
              ? 'Enter a valid price greater than 0.'
              : null;
      _quantityError =
          (quantity == null || quantity <= 0)
              ? 'Enter a valid whole quantity greater than 0.'
              : null;
    });

    return _marketItemError == null &&
        _nameError == null &&
        _priceError == null &&
        _quantityError == null;
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    if (!_validateInputs()) return;

    final selectedItem = _selectedMarketItem!;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final price = double.parse(_priceController.text.trim());
    final quantity = int.parse(_quantityController.text.trim());

    setState(() => _isSubmitting = true);

    try {
      final success = await _createNewProductListing(
        name,
        description,
        price,
        quantity,
        selectedItem.id,
        _isSell,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isSell
                  ? 'Created sell listing for "$name"!'
                  : 'Created buy listing for "$name"!',
            ),
            backgroundColor: _activeDark,
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create listing. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating listing: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
            onPressed: _isSubmitting ? null : _handleSubmit,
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

                onTap: () => setState(() => _isSell = true),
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
                onTap: () => setState(() => _isSell = false),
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
              future: widget.validMarketItems,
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
                        insights?.listingsFailed == true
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
        TextField(
          controller: _nameController,
          enabled: !_isSubmitting,
          onChanged: (_) {
            if (_nameError != null) {
              setState(() => _nameError = null);
            }
          },
          decoration: _inputDecoration(
            labelText: 'Listing Name *',
            hintText: 'e.g. Stack of Diamonds',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _descriptionController,
          enabled: !_isSubmitting,
          maxLines: 3,
          decoration: _inputDecoration(
            labelText: 'Description',
            hintText: 'Add details about your listing (optional)',
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _priceController,
                enabled: !_isSubmitting,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                onChanged: (_) {
                  if (_priceError != null) {
                    setState(() => _priceError = null);
                  }
                },
                decoration: _inputDecoration(
                  labelText: 'Unit Price *',
                  hintText: '0.00',
                  prefixText: '\$ ',
                  errorText: _priceError,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: _quantityController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_quantityError != null) {
                    setState(() => _quantityError = null);
                  }
                },
                decoration: _inputDecoration(
                  labelText: 'Quantity *',
                  hintText: '1',
                  prefixText: 'x',
                  errorText: _quantityError,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String labelText,
    required String hintText,
    String? prefixText,
    String? errorText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixText: prefixText,
      errorText: errorText,
      filled: true,
      fillColor: const Color.fromARGB(255, 248, 248, 248),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
    );
  }
}
