// The tax rates import the service modules and so package:web, so this only
// compiles for a browser:
// flutter test --platform chrome test/market_listing_test.dart
@TestOn('browser')
library;

import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/classes/market_sort.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/classes/usual_price.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const rates = OrderTaxRates(salesTaxRate: 0.05, tariffRate: 0.2);

  MarketListing listing(
    String title, {
    String item = 'Cooked Beef',
    double price = 10,
    int quantity = 5,
    bool isSell = true,
    OrderTaxRates? taxRates,
    UsualPrice? usualPrice,
  }) => MarketListing(
    product: Product.fromMap({
      'id': 1,
      'created_at': '2026-01-01T00:00:00Z',
      'name': title,
      'price': price,
      'quantity': quantity,
      'is_sell': isSell,
      'valid_market_items': {
        'id': 1,
        'created_at': '2026-01-01T00:00:00Z',
        'name': item,
        'minecraft_tag': 'minecraft:cooked_beef',
      },
    }),
    taxRates: taxRates,
    usualPrice: usualPrice,
  );

  test('is found by title, item name and tag', () {
    final steaks = listing('TestMiner steaks');
    expect(steaks.matches('steaks'), isTrue);
    expect(steaks.matches('cooked beef'), isTrue);
    expect(steaks.matches('cooked_beef'), isTrue);
    expect(steaks.matches(''), isTrue);
    expect(steaks.matches('dirt'), isFalse);
  });

  test('adds taxes when buying and takes them out when selling', () {
    expect(listing('a', taxRates: rates).finalPrice, 12.5);
    expect(listing('a', isSell: false, taxRates: rates).finalPrice, 8);
    expect(listing('a').finalPrice, 10);
  });

  group('the usual price', () {
    const usual = UsualPrice(average: 12.5, saleCount: 3);

    test('is compared before tax', () {
      int? percent({required bool isSell, OrderTaxRates? taxRates}) =>
          listing(
            'a',
            isSell: isSell,
            taxRates: taxRates,
            usualPrice: usual,
          ).percentFromUsual;

      expect(percent(isSell: true, taxRates: rates), -20);
      expect(percent(isSell: true), -20);
      expect(percent(isSell: false, taxRates: rates), -36);
      expect(percent(isSell: false), isNull);
    });

    test('needs enough sales', () {
      const fewSales = UsualPrice(average: 12.5, saleCount: 2);
      const free = UsualPrice(average: 0, saleCount: 9);
      expect(fewSales.percentDifference(10), isNull);
      expect(free.percentDifference(10), isNull);
      expect(usual.percentDifference(12.51), 0);
    });
  });

  test('sorts, with sold-out listings last', () {
    final listings = [
      listing('gone', price: 1, quantity: 0),
      listing('mid', price: 5, item: 'stone'),
      listing('cheap', price: 2, item: 'Dirt'),
      // Costs more than "mid" once taxed
      listing('taxed', price: 4.5, item: 'Apple', taxRates: rates),
      listing('mid again', price: 5, item: 'dirt'),
    ];
    List<String> sorted(MarketSort sort) => [
      for (final listing in sort.apply(listings)) listing.product.name,
    ];

    expect(sorted(MarketSort.newest), [
      'mid',
      'cheap',
      'taxed',
      'mid again',
      'gone',
    ]);
    expect(sorted(MarketSort.lowestPrice), [
      'cheap',
      'mid',
      'mid again',
      'taxed',
      'gone',
    ]);
    expect(sorted(MarketSort.highestPrice), [
      'taxed',
      'mid',
      'mid again',
      'cheap',
      'gone',
    ]);
    expect(sorted(MarketSort.itemName), [
      'taxed',
      'cheap',
      'mid again',
      'mid',
      'gone',
    ]);
  });
}
