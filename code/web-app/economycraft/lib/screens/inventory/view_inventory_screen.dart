import 'package:economycraft/classes/inventory_display_order.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/common_widgets/screen_central_body.dart';
import 'package:economycraft/screens/inventory/widgets/inventory_item_grid_tile.dart';
import 'package:economycraft/screens/inventory/widgets/widgets/inventory_item_dialog_widget.dart';
import 'package:economycraft/screens/market/widgets/new_product_listing_dialog.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ViewInventoryScreen extends StatefulWidget {
  const ViewInventoryScreen({super.key});

  @override
  State<ViewInventoryScreen> createState() => _ViewInventoryScreenState();
}

class _ViewInventoryScreenState extends State<ViewInventoryScreen> {
  late Future<List<InventoryItem>?> _inventoryItems;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Design Constants ──────────────────────────────────────────────────────

  static const Color _accentTeal = Color.fromARGB(255, 74, 237, 217);
  static const Color _accentTealLight = Color.fromARGB(255, 229, 255, 252);
  static const Color _headerBg = Color.fromARGB(255, 233, 233, 233);
  static const double _maxTileWidth = 130;

  @override
  void initState() {
    super.initState();
    _loadInventoryItems();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return BaseScreenWidget(
      onBackPressed: () => context.pop(),
      appBarTitle: const Text(
        'Inventory',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      child: ScreenCentralBody(
        screenWidth: screenWidth * 0.7,
        screenHeight: screenHeight * 0.8,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildInventoryGrid()),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: _headerBg,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Your Deposited Items',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: _refreshInventoryItems,
                icon: const Icon(Icons.refresh, color: _accentTeal),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildSearchBar(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Search items by name...',
        prefixIcon: const Icon(Icons.search, color: _accentTeal),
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
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 220, 220, 220),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 220, 220, 220),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _accentTeal, width: 2),
        ),
      ),
    );
  }

  // ── Inventory Grid ────────────────────────────────────────────────────────

  Widget _buildInventoryGrid() {
    return FutureContent<List<InventoryItem>>(
      future: _inventoryItems,
      fillsHeight: true,
      skeleton: _buildLoadingState(),
      error: Center(
        child: LoadErrorMessage(
          message: 'Could not load your inventory.',
          onRetry: _refreshInventoryItems,
        ),
      ),
      builder: (context, items) {
        if (items.isEmpty) return _buildEmptyState();

        final filteredItems = _filterItems(items);
        if (filteredItems.isEmpty) return _buildNoResultsState();

        return _buildGridView(filteredItems.inDisplayOrder());
      },
    );
  }

  Widget _buildGridView(List<InventoryItem> items) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: _maxTileWidth,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.75,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          return InventoryItemGridTile(
            inventoryItem: items[index],
            onTap: () => _showItemDialog(items[index]),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(_accentTeal),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inventory_2_outlined, color: Colors.grey[400], size: 60),
          const SizedBox(height: 16),
          const Text(
            'No items in your inventory',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Deposit items in-game or purchase them on the market to see them here.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, color: Colors.grey[400], size: 60),
          const SizedBox(height: 16),
          const Text(
            'No items match your search',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            'Try a different search term.',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  // ── Footer ────────────────────────────────────────────────────────────────

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _accentTealLight, width: 1)),
      ),
      child: Text(
        'EconomyCraft — Inventory Management',
        style: TextStyle(color: Colors.grey[600], fontSize: 14),
      ),
    );
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  List<InventoryItem> _filterItems(List<InventoryItem> items) {
    if (_searchQuery.isEmpty) return items;
    return items
        .where(
          (item) => item.marketItem.name.toLowerCase().contains(_searchQuery),
        )
        .toList();
  }

  Future<void> _showItemDialog(InventoryItem item) async {
    final wantsToSell = await showDialog<bool>(
      context: context,
      builder: (context) => InventoryItemDialogWidget(inventoryItem: item),
    );
    if (!mounted || wantsToSell != true) return;
    _showNewListingDialog(item);
  }

  /// Opens the new listing form, filled in to sell all the player has of
  /// [item].
  void _showNewListingDialog(InventoryItem item) {
    final validMarketItems = SupabaseHelper.inventory.getMarketItems();
    showDialog<bool>(
      context: context,
      builder:
          (context) => NewProductListingDialog(
            validMarketItems: validMarketItems,
            initialMarketItem: item.marketItem,
            initialQuantity: item.quantity,
          ),
    );
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  void _loadInventoryItems() {
    _inventoryItems = _fetchInventoryItems();
  }

  void _refreshInventoryItems() {
    setState(() {
      _loadInventoryItems();
    });
  }

  Future<List<InventoryItem>?> _fetchInventoryItems() {
    return SupabaseHelper.inventory.getUserInventory();
  }
}
