import 'dart:developer' as developer;

import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/modals/tariff.dart';
import 'package:economycraft/services/supabase_helper.dart';

/// The sales tax and tariff that apply when one player buys from another.
/// Rates are fractions: 0.05 is 5%.
class OrderTaxRates {
  /// Charged by the seller's colony. 0 when the seller has no colony.
  final double salesTaxRate;

  /// Charged by the buyer's colony on the seller's colony. 0 when there is no
  /// tariff between them.
  final double tariffRate;

  /// Null when the player has no colony.
  final String? sellerColonyName;
  final String? buyerColonyName;

  const OrderTaxRates({
    required this.salesTaxRate,
    required this.tariffRate,
    this.sellerColonyName,
    this.buyerColonyName,
  });

  /// Loads the current rates for a trade between the signed-in player and the
  /// owner of [listing], or null if they could not be loaded.
  static Future<OrderTaxRates?> loadForListing(Product listing) async {
    final Player currentPlayer;
    final Player listingOwner;
    try {
      final (userData, owner) =
          await (
            SupabaseHelper.player.getUserData(),
            SupabaseHelper.player.getUserByRowId(listing.player.id),
          ).wait;
      if (userData.isEmpty) return null;
      currentPlayer = Player.fromMap(userData);
      listingOwner = owner;
    } catch (e) {
      developer.log('Error loading players for order taxes: $e');
      return null;
    }

    final buyer = listing.isSell ? currentPlayer : listingOwner;
    final seller = listing.isSell ? listingOwner : currentPlayer;
    final Company? buyerColony = buyer.linkedColony;
    final Company? sellerColony = seller.linkedColony;

    var tariffRate = 0.0;
    if (buyerColony != null &&
        sellerColony != null &&
        buyerColony.id != sellerColony.id) {
      final tariffs = await SupabaseHelper.company.fetchTariffsSetByColony(
        buyerColony.id,
      );
      if (tariffs == null) return null;
      tariffRate = _rateOn(sellerColony.id, tariffs);
    }

    return OrderTaxRates(
      salesTaxRate: sellerColony?.taxRate ?? 0,
      tariffRate: tariffRate,
      sellerColonyName: sellerColony?.name,
      buyerColonyName: buyerColony?.name,
    );
  }

  static double _rateOn(int targetColonyId, List<Tariff> tariffs) {
    for (final tariff in tariffs) {
      if (tariff.targetCompanyId == targetColonyId) return tariff.rate;
    }
    return 0;
  }
}
