import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/my_listing.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/confirmation_dialog_widget.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/load_error_message.dart';
import 'package:economycraft/common_widgets/screen_central_body.dart';
import 'package:economycraft/screens/market/widgets/edit_listing_dialog.dart';
import 'package:economycraft/screens/market/widgets/my_listing_tile.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// The player's own buy and sell listings, where they can edit and remove them.
class MyListingsScreen extends StatefulWidget {
  /// Whether to open on the sell listings or the buy listings.
  final bool initialShowSelling;

  const MyListingsScreen({super.key, this.initialShowSelling = true});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen>
    with SnackbarService {
  late Future<List<MyListing>?> _listingsFuture;
  late bool _showSelling;

  @override
  void initState() {
    super.initState();
    _showSelling = widget.initialShowSelling;
    _listingsFuture = _fetchListings();
  }

  Future<List<MyListing>?> _fetchListings() =>
      SupabaseHelper.product.getMyListings();

  Future<bool> _removeListing(int productId) =>
      SupabaseHelper.product.deleteProduct(productId);

  void _refresh() => setState(() {
    _listingsFuture = _fetchListings();
  });

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _handleEdit(MyListing listing) async {
    final shouldReload = await showDialog<bool>(
      context: context,
      builder:
          (context) =>
              EditListingDialog(listing: listing, onOutdated: _refresh),
    );
    if (shouldReload == true && mounted) _refresh();
  }

  Future<void> _handleRemove(MyListing listing) async {
    final product = listing.product;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => ConfirmationDialogWidget(
            title: 'Remove this listing?',
            content: _removalMessage(listing),
            confirmButtonText: 'Remove',
            cancelButtonText: 'Back',
            isDestructiveAction: true,
          ),
    );
    if (confirmed != true || !mounted) return;

    final removed = await _removeListing(product.id);
    if (!mounted) return;

    if (removed) {
      showSuccessSnackbar(context, '"${product.name}" was removed.');
    } else {
      showErrorSnackbar(context, 'Could not remove "${product.name}".');
    }
    _refresh();
  }

  String _removalMessage(MyListing listing) {
    final product = listing.product;
    final openQuantity = listing.openOrderQuantity;
    final removal = '"${product.name}" will be taken off the market.';
    if (openQuantity == 0) return removal;

    return product.isSell
        ? '$removal Orders already placed stay open: you still have to deliver '
            '$openQuantity of this item.'
        : '$removal Orders already placed stay open: $openQuantity of this item '
            'still have to be delivered to you.';
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);

    return BaseScreenWidget(
      appBarTitle: const Text(
        'My Listings',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      appBarActions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh),
          onPressed: _refresh,
        ),
        const SizedBox(width: 12),
      ],
      child: ScreenCentralBody(
        screenWidth: screenSize.width * 0.7,
        screenHeight: screenSize.height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: _buildTypeSwitch(),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(child: _buildListings()),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSwitch() {
    final theme =
        _showSelling ? AppColorThemes.diamond : AppColorThemes.emerald;

    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<bool>(
        segments: const [
          ButtonSegment(
            value: true,
            icon: Icon(Icons.sell_outlined),
            label: Text('Selling'),
          ),
          ButtonSegment(
            value: false,
            icon: Icon(Icons.shopping_bag_outlined),
            label: Text('Buying'),
          ),
        ],
        selected: {_showSelling},
        showSelectedIcon: false,
        onSelectionChanged:
            (selection) => setState(() => _showSelling = selection.first),
        style: SegmentedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          selectedBackgroundColor: theme.soft,
          selectedForegroundColor: theme.dark,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildListings() {
    return FutureContent<List<MyListing>>(
      future: _listingsFuture,
      fillsHeight: true,
      skeleton: const Center(child: CircularProgressIndicator()),
      error: Center(
        child: LoadErrorMessage(
          message: 'Could not load your listings.',
          onRetry: _refresh,
        ),
      ),
      builder: (context, listings) {
        final shown =
            listings
                .where((listing) => listing.product.isSell == _showSelling)
                .toList();
        if (shown.isEmpty) return _buildEmptyState();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: shown.length,
          itemBuilder: (context, index) {
            final listing = shown[index];
            return MyListingTile(
              key: ValueKey(listing.product.id),
              listing: listing,
              onEdit: () => _handleEdit(listing),
              onRemove: () => _handleRemove(listing),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Text(
        _showSelling
            ? 'You are not selling anything.'
            : 'You are not asking to buy anything.',
        style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
      ),
    );
  }
}
