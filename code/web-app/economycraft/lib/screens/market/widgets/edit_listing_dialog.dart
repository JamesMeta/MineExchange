import 'package:economycraft/classes/listing_details_controller.dart';
import 'package:economycraft/classes/listing_update_result.dart';
import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/my_listing.dart';
import 'package:economycraft/screens/market/widgets/listing_details_fields.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Edits one of the player's own listings. Closes with true once it is saved.
class EditListingDialog extends StatefulWidget {
  final MyListing listing;

  /// Called when saving shows that [listing] is out of date.
  final VoidCallback onOutdated;

  const EditListingDialog({
    super.key,
    required this.listing,
    required this.onOutdated,
  });

  @override
  State<EditListingDialog> createState() => _EditListingDialogState();
}

class _EditListingDialogState extends State<EditListingDialog>
    with SnackbarService {
  late final ListingDetailsController _details;
  bool _isSaving = false;
  bool _isOutdated = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _details = ListingDetailsController.fromProduct(widget.listing.product);
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<ListingUpdateResult> _updateListing() {
    final product = widget.listing.product;
    return SupabaseHelper.product.updateProduct(
      productId: product.id,
      name: _details.name,
      description: _details.description,
      price: _details.price!,
      quantity: _details.quantity!,
      expectedQuantity: product.quantity,
    );
  }

  Future<void> _handleSave() async {
    var isValid = false;
    setState(() {
      isValid = _details.validate();
      _isSaving = isValid;
      _saveError = null;
    });
    if (!isValid) return;

    final result = await _updateListing();
    if (!mounted) return;

    if (result == ListingUpdateResult.saved) {
      showSuccessSnackbar(context, 'Listing updated.');
      context.pop(true);
      return;
    }

    setState(() {
      _isSaving = false;
      _isOutdated = result == ListingUpdateResult.listingChanged;
      _saveError =
          _isOutdated
              ? 'Someone ordered from this listing or it changed while you '
                  'were editing, so nothing was saved. Close this window and '
                  'edit it again.'
              : 'Could not save your changes. Please try again.';
    });
    if (_isOutdated) widget.onOutdated();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.listing.product;
    final theme =
        product.isSell ? AppColorThemes.diamond : AppColorThemes.emerald;

    return MarketDialogFrame(
      title: 'Edit Listing',
      badgeLabel:
          '${product.isSell ? 'Selling' : 'Buying'} • '
          '${product.marketItem.name}',
      accentColor: theme.primary,
      lightTintColor: theme.light,
      darkAccentColor: theme.dark,
      actionLabel: 'Save Changes',
      actionIcon: Icons.save_outlined,
      onCompleteAction: _handleSave,
      isActionEnabled: !_isOutdated,
      errorMessage: _saveError,
      bodyChildren: [
        ListingDetailsFields(
          controller: _details,
          accentColor: theme.primary,
          isEnabled: !_isSaving,
          quantityLabel:
              product.isSell ? 'Quantity Left to Sell' : 'Quantity Left to Buy',
        ),
        const SizedBox(height: 16),
        Text(
          _explanation(),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  String _explanation() {
    final openQuantity = widget.listing.openOrderQuantity;
    return [
      if (openQuantity > 0)
        '$openQuantity more in open orders are not included in the quantity. '
            'They are added back if the order is cancelled.',
      'Orders already placed keep their item, quantity and price. To change '
          'the item, remove this listing and post a new one.',
    ].join('\n\n');
  }
}
