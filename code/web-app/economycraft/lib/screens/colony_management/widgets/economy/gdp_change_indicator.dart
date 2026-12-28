import 'package:economycraft/classes/colony_gdp_change.dart';
import 'package:economycraft/classes/economy_format.dart';
import 'package:economycraft/common_widgets/change_indicator.dart';

/// The weekly GDP change for a stat tile, or null when there is no week of
/// history to compare with.
ChangeIndicator? buildGdpChangeIndicator(ColonyGdpChange? change) {
  if (change == null) return null;
  final fraction = change.fraction;
  return ChangeIndicator(
    change: change.amount,
    label:
        fraction == null
            ? formatWholeCurrency(change.amount)
            : formatRatePercent(fraction.abs()),
    tooltip: 'Was ${formatWholeCurrency(change.previous)} a week earlier',
  );
}
