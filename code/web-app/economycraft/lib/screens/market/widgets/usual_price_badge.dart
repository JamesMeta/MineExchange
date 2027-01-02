import 'package:economycraft/classes/usual_price.dart';
import 'package:economycraft/screens/market/widgets/market_shared_widgets.dart';
import 'package:flutter/material.dart';

/// Says how a listing's price compares with what the item usually sells for,
/// such as "12% below average". Green when that is good for the player.
class UsualPriceBadge extends StatelessWidget {
  final UsualPrice usualPrice;

  /// How far the listing is from [usualPrice], in whole percent.
  final int percentDifference;

  /// True when the player would buy from the listing, so cheaper is better.
  final bool isBuying;

  const UsualPriceBadge({
    super.key,
    required this.usualPrice,
    required this.percentDifference,
    required this.isBuying,
  });

  @override
  Widget build(BuildContext context) {
    final (background, textColor) = _colors;
    return Tooltip(
      message:
          'Sold for ${formatMarketCurrency(usualPrice.average)} on average, '
          'before tax (${usualPrice.saleCount} sales in the last '
          '${UsualPrice.days} days)',
      child: MarketTagBadge(
        tag: _label,
        backgroundColor: background,
        textColor: textColor,
      ),
    );
  }

  String get _label {
    if (percentDifference == 0) return 'Average price';
    final side = percentDifference < 0 ? 'below' : 'above';
    return '${percentDifference.abs()}% $side average';
  }

  (Color, Color) get _colors {
    if (percentDifference == 0) return (Colors.grey[100]!, Colors.grey[700]!);
    final isGood = (percentDifference < 0) == isBuying;
    return isGood
        ? (MarketTheme.emeraldGreenLight, MarketTheme.emeraldGreenDark)
        : (MarketTheme.warningAmberLight, MarketTheme.warningAmber);
  }
}
