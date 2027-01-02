import 'package:economycraft/classes/modals/product.dart';
import 'package:flutter/widgets.dart';

/// The text and errors of the fields a player fills in for a listing. Used for
/// new listings and for editing one.
class ListingDetailsController {
  final TextEditingController nameField;
  final TextEditingController descriptionField;
  final TextEditingController priceField;
  final TextEditingController quantityField;

  /// 0 when editing, because a listing can have none left.
  final int minQuantity;

  String? nameError;
  String? priceError;
  String? quantityError;

  ListingDetailsController()
    : nameField = TextEditingController(),
      descriptionField = TextEditingController(),
      priceField = TextEditingController(),
      quantityField = TextEditingController(),
      minQuantity = 1;

  ListingDetailsController.fromProduct(Product product)
    : nameField = TextEditingController(text: product.name),
      descriptionField = TextEditingController(text: product.description),
      priceField = TextEditingController(
        text: product.price.toStringAsFixed(2),
      ),
      quantityField = TextEditingController(text: '${product.quantity}'),
      minQuantity = 0;

  String get name => nameField.text.trim();
  String get description => descriptionField.text.trim();
  double? get price => double.tryParse(priceField.text.trim());
  int? get quantity => int.tryParse(quantityField.text.trim());

  /// Sets the error of each field and returns whether there are none.
  bool validate() {
    final price = this.price;
    final quantity = this.quantity;

    nameError = name.isEmpty ? 'Listing name is required.' : null;
    priceError =
        price == null || !price.isFinite || price <= 0
            ? 'Enter a valid price greater than 0.'
            : null;
    quantityError =
        quantity == null || quantity < minQuantity
            ? 'Enter a whole number of at least $minQuantity.'
            : null;

    return nameError == null && priceError == null && quantityError == null;
  }

  void dispose() {
    nameField.dispose();
    descriptionField.dispose();
    priceField.dispose();
    quantityField.dispose();
  }
}
