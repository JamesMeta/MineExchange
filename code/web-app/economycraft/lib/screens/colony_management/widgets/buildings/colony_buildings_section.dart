import 'package:economycraft/classes/blockhut.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/blockhut_grid_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/blockhut_purchase_dialog.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/blockhut_sort.dart';
import 'package:economycraft/screens/colony_management/widgets/buildings/blockhut_tile_skeleton.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Buildings section: a grid of the blockhuts the owner can buy.
///
/// Works like the market, except the money goes to no one: it is taken from
/// the owner's balance and the huts are added to their inventory.
class ColonyBuildingsSection extends StatefulWidget {
  const ColonyBuildingsSection({super.key});

  @override
  State<ColonyBuildingsSection> createState() => _ColonyBuildingsSectionState();
}

class _ColonyBuildingsSectionState extends State<ColonyBuildingsSection>
    with SnackbarService {
  static const SliverGridDelegate _gridDelegate =
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 200,
        mainAxisExtent: 220,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      );

  late Future<_BuildingsData?> _buildingsFuture;
  String _searchQuery = '';
  BlockhutSort _sort = BlockhutSort.relevance;

  @override
  void initState() {
    super.initState();
    _buildingsFuture = _fetchBuildings();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildToolbar(),
        const SizedBox(height: 16),
        Expanded(
          // The grid can't be used while it refreshes, so nothing is bought
          // at a price that is about to change.
          child: FutureContent<_BuildingsData>(
            future: _buildingsFuture,
            skeleton: _buildSkeleton(),
            error: _buildLoadError(),
            fillsHeight: true,
            builder: (context, data) => _buildGrid(data),
          ),
        ),
      ],
    );
  }

  // ── Layout ─────────────────────────────────────────────────────────────────

  Widget _buildToolbar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: (query) => setState(() => _searchQuery = query),
            decoration: InputDecoration(
              hintText: 'Search blockhuts',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.surfaceWhite,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _buildSortMenu(),
        const SizedBox(width: 12),
        IconButton.filledTonal(
          onPressed: _refresh,
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }

  Widget _buildSortMenu() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<BlockhutSort>(
          value: _sort,
          borderRadius: BorderRadius.circular(12),
          icon: const Icon(Icons.expand_more),
          onChanged: (sort) {
            if (sort != null) setState(() => _sort = sort);
          },
          items: [
            for (final sort in BlockhutSort.values)
              DropdownMenuItem(
                value: sort,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(sort.icon, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      sort.label,
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// As many placeholder tiles as fit, laid out like the grid.
  Widget _buildSkeleton() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: _gridDelegate,
      itemBuilder: (context, index) => const BlockhutTileSkeleton(),
    );
  }

  Widget _buildGrid(_BuildingsData data) {
    final visibleHuts = _sort.apply(_applySearch(data.blockhuts));
    if (visibleHuts.isEmpty) {
      return const Center(
        child: Text(
          'No blockhuts match your search.',
          style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
        ),
      );
    }

    return GridView.builder(
      gridDelegate: _gridDelegate,
      itemCount: visibleHuts.length,
      itemBuilder: (context, index) {
        final hut = visibleHuts[index];
        final owned = data.ownedQuantities[hut.id] ?? 0;
        return BlockhutGridTile(
          blockhut: hut,
          ownedQuantity: owned,
          onTap: () => _openPurchaseDialog(hut, owned),
        );
      },
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            size: 50,
            color: AppColors.errorRedDark,
          ),
          const SizedBox(height: 15),
          const Text(
            'Could not load the blockhuts.',
            style: TextStyle(fontSize: 20, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, size: 22),
            label: const Text('Try again'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.diamondBlueDark,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  List<Blockhut> _applySearch(List<Blockhut> blockhuts) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return blockhuts;
    return blockhuts
        .where((hut) => hut.name.toLowerCase().contains(query))
        .toList();
  }

  // ── Purchasing ─────────────────────────────────────────────────────────────

  Future<void> _openPurchaseDialog(Blockhut hut, int ownedQuantity) async {
    int? purchasedQuantity;
    final purchased = await showDialog<bool>(
      context: context,
      builder:
          (_) => BlockhutPurchaseDialog(
            blockhut: hut,
            ownedQuantity: ownedQuantity,
            loadBalance: _fetchBalance,
            onPurchase: (quantity) async {
              final succeeded = await _purchaseBlockhut(hut, quantity);
              if (succeeded) purchasedQuantity = quantity;
              return succeeded;
            },
          ),
    );
    if (!mounted || purchased != true) return;

    showSuccessSnackbar(
      context,
      'Bought $purchasedQuantity × ${hut.name}. Withdraw it from your '
      'inventory in-game.',
      duration: const Duration(seconds: 4),
    );
    _refresh();
  }

  /// Charges the owner for [quantity] of [hut], then adds them to their
  /// inventory. Refunds the charge if the huts can't be added. Resolves to
  /// true on success.
  ///
  /// Uses client-side table calls for now; to move to an RPC later so the
  /// charge and the inventory update can't be half-applied.
  Future<bool> _purchaseBlockhut(Blockhut hut, int quantity) async {
    if (quantity <= 0) return false;

    // Re-read the balance so a stale value from the dialog isn't written back.
    final balance = await _fetchBalance();
    final total = hut.price * quantity;
    if (balance == null || balance < total) return false;

    final charged = await SupabaseHelper.player.updatePlayerBalance(
      balance - total,
    );
    if (charged != true) return false;

    final delivered = await _addToInventory(hut, quantity);
    if (!delivered) {
      await SupabaseHelper.player.updatePlayerBalance(balance);
      return false;
    }
    return true;
  }

  /// Adds [quantity] of [hut] to the owner's inventory row for it, creating
  /// the row if they hold none yet.
  Future<bool> _addToInventory(Blockhut hut, int quantity) async {
    final playerId = await SupabaseHelper.player.getPlayerId();
    if (playerId == 0) return false;

    final existing = await SupabaseHelper.inventory
        .getUserInventoryItemByMarketItemId(hut.id, playerId);
    if (existing != null) {
      final updated = await SupabaseHelper.inventory.updateInventoryQuantity(
        existing.id,
        existing.quantity + quantity,
      );
      return updated == true;
    }

    final inserted = await SupabaseHelper.inventory.forceAddItemToInventory([
      {'market_item_id': hut.id, 'quantity': quantity},
    ]);
    return inserted == true;
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Loads the catalogue priced for today's economy, and how many of each
  /// hut the owner holds. Fails if the cost multiplier can't be loaded, so
  /// huts are never sold at an out-of-date price.
  Future<_BuildingsData?> _fetchBuildings() async {
    final (blockhuts, inventory, metrics) =
        await (
          Blockhut.loadCatalog(),
          SupabaseHelper.inventory.getUserInventory(),
          SupabaseHelper.loan.getEconomyMetrics(),
        ).wait;
    if (inventory == null || metrics == null) return null;

    return _BuildingsData(
      blockhuts: [
        for (final hut in blockhuts)
          hut.withCostMultiplier(metrics.costMultiplier),
      ],
      ownedQuantities: {
        for (final item in inventory) item.marketItem.id: item.quantity,
      },
    );
  }

  /// The signed-in owner's balance, or null if it could not be loaded.
  Future<double?> _fetchBalance() async {
    final userData = await SupabaseHelper.player.getUserData();
    return (userData['money'] as num?)?.toDouble();
  }

  void _refresh() {
    setState(() {
      _buildingsFuture = _fetchBuildings();
    });
  }
}

/// Everything the section needs from one load.
class _BuildingsData {
  final List<Blockhut> blockhuts;

  /// `valid_market_items` id → quantity the owner holds.
  final Map<int, int> ownedQuantities;

  const _BuildingsData({
    required this.blockhuts,
    required this.ownedQuantities,
  });
}
