import 'package:economycraft/classes/listing_details_controller.dart';
import 'package:economycraft/classes/sellable_stock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sold and listed items are not available', () {
    expect(const SellableStock(held: 10, sold: 3, listed: 4).available, 3);
    expect(const SellableStock(held: 2, sold: 5).available, 0);
    expect(const SellableStock().available, 0);
  });

  test('the summary only lists what applies', () {
    expect(const SellableStock().summary, 'You have none of this item');
    expect(const SellableStock(held: 5).summary, 'You have 5 available');
    expect(
      const SellableStock(held: 5, sold: 3).summary,
      'You have 5: 3 already sold, 2 available',
    );
  });

  test('a quantity is only limited when an amount is given', () {
    final details = ListingDetailsController();
    addTearDown(details.dispose);
    details.nameField.text = 'Dirt';
    details.priceField.text = '1';
    details.quantityField.text = '5';

    expect(details.validate(), isTrue);
    expect(details.validate(availableQuantity: 5), isTrue);
    expect(details.validate(availableQuantity: 4), isFalse);
    expect(details.quantityError, 'You only have 4 available to sell.');
    expect(details.validate(availableQuantity: 0), isFalse);
    expect(details.quantityError, 'You have none available to sell.');
  });
}
