import 'package:economycraft/classes/order_tax_rates.dart';

/// How an order's money splits between the seller and the two colonies.
///
/// Must match the sums in the `process_order` database function
/// (schema/functions/order_payments.sql), which decides what is really paid.
class OrderPriceBreakdown {
  /// Absorbs floating point error, so 1.005 rounds up like it does in the
  /// database.
  static const _centTolerance = 1e-6;

  /// What the seller receives.
  final double sellerReceives;
  final double salesTax;
  final double tariffTax;

  const OrderPriceBreakdown._({
    required this.sellerReceives,
    required this.salesTax,
    required this.tariffTax,
  });

  /// For sell listings: taxes are added on top of the listing price.
  factory OrderPriceBreakdown.taxesAdded({
    required double unitPrice,
    required int quantity,
    required OrderTaxRates rates,
  }) {
    final payment = _roundToCents(unitPrice * quantity);
    return OrderPriceBreakdown._(
      sellerReceives: payment,
      salesTax: _roundToCents(payment * rates.salesTaxRate),
      tariffTax: _roundToCents(payment * rates.tariffRate),
    );
  }

  /// For buy listings: the listing price is all the buyer pays, and taxes
  /// come out of it.
  ///
  /// Rates apply to what the seller receives, as on sell listings, so the
  /// taxes can never use up the whole price. Taxes round down to the cent.
  factory OrderPriceBreakdown.taxesDeducted({
    required double unitPrice,
    required int quantity,
    required OrderTaxRates rates,
  }) {
    final total = _roundToCents(unitPrice * quantity);
    final divisor = 1 + rates.salesTaxRate + rates.tariffRate;
    final salesTax = _floorToCents(total * rates.salesTaxRate / divisor);
    final tariffTax = _floorToCents(total * rates.tariffRate / divisor);
    return OrderPriceBreakdown._(
      sellerReceives: _roundToCents(total - salesTax - tariffTax),
      salesTax: salesTax,
      tariffTax: tariffTax,
    );
  }

  double get buyerPays => _roundToCents(sellerReceives + salesTax + tariffTax);

  static double _roundToCents(double amount) {
    return (amount * 100 + _centTolerance).round() / 100;
  }

  static double _floorToCents(double amount) {
    return (amount * 100 + _centTolerance).floor() / 100;
  }
}
