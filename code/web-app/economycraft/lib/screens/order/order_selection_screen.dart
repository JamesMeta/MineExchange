import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/classes/modals/order.dart';
import 'package:economycraft/classes/order_inventory_lookup.dart';
import 'package:economycraft/classes/order_role.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/common_widgets/screen_central_body.dart';
import 'package:economycraft/screens/order/widgets/automatic_fulfillment_toggle.dart';
import 'package:economycraft/screens/order/widgets/order_details_dialog.dart';
import 'package:economycraft/screens/order/widgets/order_list.dart';
import 'package:economycraft/screens/order/widgets/order_role_switch.dart';
import 'package:economycraft/screens/order/widgets/orders_how_it_works_dialog.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Single screen for every order the player is part of. A switch flips
/// between orders they bought and orders they have to sell.
class OrderSelectionScreen extends StatefulWidget {
  final OrderRole initialRole;

  const OrderSelectionScreen({super.key, this.initialRole = OrderRole.buyer});

  @override
  State<OrderSelectionScreen> createState() => _OrderSelectionScreenState();
}

class _OrderSelectionScreenState extends State<OrderSelectionScreen>
    with SnackbarService {
  late OrderRole _selectedRole;
  late Future<List<Order>?> _buyerOrdersFuture;
  late Future<List<Order>?> _sellerOrdersFuture;
  late Future<List<InventoryItem>?> _inventoryFuture;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
    _loadData();
  }

  void _loadData() {
    _buyerOrdersFuture = _getUserIsBuyerOrders();
    _sellerOrdersFuture = _getUserIsSellerOrders();
    _inventoryFuture = _getUserInventoryItems();
  }

  void _refresh() => setState(_loadData);

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return BaseScreenWidget(
      appBarTitle: const Text(
        'Orders',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      appBarActions: [
        AutomaticFulfillmentToggle(
          loadEnabled: _isAutomaticOrderFulfillmentEnabled,
          saveEnabled: _updateAutomaticOrderFulfillment,
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _refresh,
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextButton.icon(
            onPressed: _showHowItWorks,
            icon: const Icon(Icons.help_outline),
            label: const Text('How it works'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.diamondBlueDark,
            ),
          ),
        ),
      ],
      child: ScreenCentralBody(
        screenWidth: screenSize.width * 0.7,
        screenHeight: screenSize.height * 0.8,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              _buildControls(),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: OrderList(
                  key: ValueKey(_selectedRole),
                  role: _selectedRole,
                  ordersFuture:
                      _selectedRole == OrderRole.buyer
                          ? _buyerOrdersFuture
                          : _sellerOrdersFuture,
                  inventoryFuture: _inventoryFuture,
                  onRetry: _refresh,
                  onDeliver: _handleDeliver,
                  onReceive: _handleReceive,
                  onCancel: _handleCancel,
                  onViewDetails: _showOrderDetails,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Controls ──────────────────────────────────────────────────────────────

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: OrderRoleSwitch(
        selectedRole: _selectedRole,
        onChanged: (role) => setState(() => _selectedRole = role),
      ),
    );
  }

  // ── Dialogs ───────────────────────────────────────────────────────────────

  void _showHowItWorks() {
    showDialog<void>(
      context: context,
      builder: (context) => const OrdersHowItWorksDialog(),
    );
  }

  void _showOrderDetails(Order order) {
    showDialog<void>(
      context: context,
      builder:
          (context) => OrderDetailsDialog(order: order, role: _selectedRole),
    );
  }

  Future<bool> _confirm({
    required String title,
    required String content,
    required String confirmButtonText,
    bool isDestructiveAction = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => ConfirmationDialogWidget(
            title: title,
            content: content,
            confirmButtonText: confirmButtonText,
            cancelButtonText: 'Back',
            isDestructiveAction: isDestructiveAction,
          ),
    );
    return confirmed == true;
  }

  // ── Order actions ─────────────────────────────────────────────────────────

  String _itemName(Order order) =>
      order.product?.marketItem.name ?? order.product?.name ?? 'items';

  /// Seller sends the ordered items to the buyer, then marks the order
  /// delivered. Inventory is re-checked first so a stale view can't send
  /// more than the seller holds.
  Future<void> _handleDeliver(Order order) async {
    final itemName = _itemName(order);
    final confirmed = await _confirm(
      title: 'Deliver order #${order.id}?',
      content:
          '${order.quantity}× $itemName will be moved from your inventory to '
          'the buyer and the order will be marked as delivered.',
      confirmButtonText: 'Deliver',
    );
    if (!confirmed || !mounted) return;

    final inventory = await _getUserInventoryItems();
    if (!mounted) return;
    if (inventory == null) {
      showErrorSnackbar(context, 'Could not check your inventory.');
      return;
    }

    final heldItem = inventory.itemForOrder(order);
    final heldQuantity = heldItem?.quantity ?? 0;
    if (heldItem == null || heldQuantity < order.quantity) {
      showErrorSnackbar(
        context,
        'You need ${order.quantity} $itemName but only have $heldQuantity.',
      );
      _refresh();
      return;
    }

    // Once items move, the order must be marked delivered even if the
    // player leaves the screen, so no mounted checks between these two.
    final transferred = await _transferInventoryItems(
      recipientId: order.userId,
      inventoryId: heldItem.id,
      quantity: order.quantity,
    );
    final delivered =
        transferred == true ? await _markOrderDelivered(order.id) : null;
    if (!mounted) return;

    if (transferred != true) {
      showErrorSnackbar(
        context,
        'Could not send the items to the buyer. Nothing was delivered.',
      );
    } else if (delivered != true) {
      showErrorSnackbar(
        context,
        'Items were sent, but the order could not be marked as delivered. '
        'Do not deliver again; contact an admin.',
        duration: const Duration(seconds: 8),
      );
    } else {
      showSuccessSnackbar(context, 'Order #${order.id} delivered.');
    }
    _refresh();
  }

  /// Buyer acknowledges a delivered order.
  Future<void> _handleReceive(Order order) async {
    final confirmed = await _confirm(
      title: 'Mark order #${order.id} as received?',
      content:
          'Confirm you received ${order.quantity}× ${_itemName(order)}. '
          'This completes the order and cannot be undone.',
      confirmButtonText: 'Mark received',
    );
    if (!confirmed || !mounted) return;

    final received = await _markOrderReceived(order.id);
    if (!mounted) return;

    if (received == true) {
      showSuccessSnackbar(context, 'Order #${order.id} marked as received.');
    } else {
      showErrorSnackbar(context, 'Could not mark the order as received.');
    }
    _refresh();
  }

  /// Either side can cancel while nothing has been delivered.
  Future<void> _handleCancel(Order order) async {
    if (order.complete || order.received) {
      showWarningSnackbar(
        context,
        'Items have already been delivered, this order can no longer be cancelled.',
      );
      return;
    }

    final confirmed = await _confirm(
      title: 'Cancel order #${order.id}?',
      content:
          'This cancels the order for ${order.quantity}× ${_itemName(order)}. '
          'This cannot be undone.',
      confirmButtonText: 'Cancel order',
      isDestructiveAction: true,
    );
    if (!confirmed || !mounted) return;

    final cancelled = await _cancelOrder(order.id);
    if (!mounted) return;

    if (cancelled) {
      showSuccessSnackbar(context, 'Order #${order.id} cancelled.');
    } else {
      showErrorSnackbar(context, 'Could not cancel the order.');
    }
    _refresh();
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  Future<List<Order>?> _getUserIsBuyerOrders() async {
    return SupabaseHelper.order.getOrdersUserIsBuyer();
  }

  Future<List<Order>?> _getUserIsSellerOrders() async {
    return SupabaseHelper.order.getOrdersUserIsSeller();
  }

  Future<List<InventoryItem>?> _getUserInventoryItems() async {
    return SupabaseHelper.inventory.getUserInventory();
  }

  Future<bool?> _markOrderReceived(int orderId) async {
    return SupabaseHelper.order.markOrderAsReceived(orderId);
  }

  Future<bool?> _markOrderDelivered(int orderId) async {
    return SupabaseHelper.order.markOrderAsComplete(orderId);
  }

  Future<bool?> _transferInventoryItems({
    required int recipientId,
    required int inventoryId,
    required int quantity,
  }) async {
    return SupabaseHelper.inventory.transferItemsFromInventory(
      inventoryId: inventoryId,
      quantity: quantity,
      recipientId: recipientId,
    );
  }

  //Only allow if order has not been delivered yet. I.E still in processing
  Future<bool> _cancelOrder(int orderId) async {
    return SupabaseHelper.order.cancelOrder(orderId);
  }

  Future<bool?> _isAutomaticOrderFulfillmentEnabled() async {
    return SupabaseHelper.player.isAutomaticOrderFulfillmentEnabled();
  }

  Future<bool?> _updateAutomaticOrderFulfillment(bool newValue) async {
    return SupabaseHelper.player.updateAutomaticOrderFulfillment(newValue);
  }
}
