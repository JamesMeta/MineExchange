import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/order_tax_rates.dart';
import 'package:economycraft/services/supabase_helper.dart';

/// The tax rates between the signed-in player and every other player, so a
/// whole list of listings can be priced without a request for each.
///
/// The purchase windows load fresh rates with [OrderTaxRates.loadForListing].
class MarketTaxRates {
  /// Null when the player has no colony.
  final Company? playerColony;

  /// Tariffs the player's colony charges when they buy, by the seller's
  /// colony.
  final Map<int, double> tariffsWhenBuying;

  /// Tariffs other colonies charge when the player sells, by the buyer's
  /// colony.
  final Map<int, double> tariffsWhenSelling;

  const MarketTaxRates({
    this.playerColony,
    this.tariffsWhenBuying = const {},
    this.tariffsWhenSelling = const {},
  });

  /// Null if any part could not be loaded.
  static Future<MarketTaxRates?> load() async {
    final userData = await SupabaseHelper.player.getUserData();
    if (userData.isEmpty) return null;

    final colony = Player.fromMap(userData).linkedColony;
    if (colony == null) return const MarketTaxRates();

    final (setByColony, onColony) =
        await (
          SupabaseHelper.company.fetchTariffsSetByColony(colony.id),
          SupabaseHelper.company.fetchTariffsOnColony(colony.id),
        ).wait;
    if (setByColony == null || onColony == null) return null;

    return MarketTaxRates(
      playerColony: colony,
      tariffsWhenBuying: {
        for (final tariff in setByColony) tariff.targetCompanyId: tariff.rate,
      },
      tariffsWhenSelling: {
        for (final tariff in onColony) tariff.companyId: tariff.rate,
      },
    );
  }

  /// The rates when the player orders from [listing].
  OrderTaxRates forListing(Product listing) {
    final ownerColony = listing.player.linkedColony;
    final sellerColony = listing.isSell ? ownerColony : playerColony;
    final buyerColony = listing.isSell ? playerColony : ownerColony;
    final tariffs = listing.isSell ? tariffsWhenBuying : tariffsWhenSelling;

    return OrderTaxRates(
      salesTaxRate: sellerColony?.taxRate ?? 0,
      tariffRate:
          ownerColony == null || ownerColony.id == playerColony?.id
              ? 0
              : tariffs[ownerColony.id] ?? 0,
      sellerColonyName: sellerColony?.name,
      buyerColonyName: buyerColony?.name,
    );
  }
}
