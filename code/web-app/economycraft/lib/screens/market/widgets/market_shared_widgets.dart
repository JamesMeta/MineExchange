import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:economycraft/classes/market_listing.dart';
import 'package:economycraft/classes/modals/market_item.dart';
import 'package:economycraft/classes/modals/product.dart';
import 'package:economycraft/classes/price_vs_time.dart';
import 'package:economycraft/common_widgets/inline_error_message.dart';
import 'package:economycraft/common_widgets/linegraph_1_widget.dart';
import 'package:economycraft/screens/market/widgets/market_listing_price.dart';
import 'package:economycraft/screens/market/widgets/usual_price_badge.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

/// Color palette and styling tokens aligned with the EconomyCraft app theme.
class MarketTheme {
  MarketTheme._();

  // Diamond Blue — used for For Sale listings (isSell == true)
  static const Color diamondBlue = Color.fromARGB(255, 74, 237, 217);
  static const Color diamondBlueLight = Color.fromARGB(255, 229, 255, 252);
  static const Color diamondBlueDark = Color.fromARGB(255, 0, 150, 136);

  // Emerald Green — used for Wanted listings (isSell == false)
  static const Color emeraldGreen = Color.fromARGB(255, 23, 221, 97);
  static const Color emeraldGreenLight = Color.fromARGB(255, 229, 255, 239);
  static const Color emeraldGreenDark = Color.fromARGB(255, 16, 150, 66);

  // Neutral surface & text colors (matching loan screens)
  static const Color headerBg = Color.fromARGB(255, 233, 233, 233);
  static const Color textDark = Color.fromARGB(255, 50, 50, 50);
  static const Color borderColor = Color.fromARGB(255, 220, 220, 220);
  static const Color cardShadow = Color.fromARGB(30, 0, 0, 0);
  static const Color warningAmber = Color.fromARGB(255, 230, 130, 0);
  static const Color warningAmberLight = Color.fromARGB(255, 255, 243, 224);

  static Color primary(bool isSellMode) =>
      isSellMode ? diamondBlue : emeraldGreen;

  static Color light(bool isSellMode) =>
      isSellMode ? diamondBlueLight : emeraldGreenLight;

  static Color dark(bool isSellMode) =>
      isSellMode ? diamondBlueDark : emeraldGreenDark;
}

final NumberFormat _currencyFormatter = NumberFormat.currency(
  symbol: '\$',
  decimalDigits: 2,
);

String formatMarketCurrency(double amount) => _currencyFormatter.format(amount);

/// Formats a listing's `createdAt` timestamp into a readable date/time string.
String formatListingTimestamp(String rawDate) {
  final parsed = DateTime.tryParse(rawDate)?.toLocal();
  if (parsed == null) return rawDate;

  final now = DateTime.now();
  final diff = now.difference(parsed);

  if (diff.inMinutes < 1 && !diff.isNegative) {
    return 'Just now';
  }
  if (diff.inHours < 1 && !diff.isNegative) {
    return '${diff.inMinutes}m ago';
  }
  if (diff.inDays < 1 && !diff.isNegative) {
    return '${diff.inHours}h ago';
  }
  if (diff.inDays < 7 && !diff.isNegative) {
    return '${diff.inDays}d ago';
  }
  return DateFormat('MMM d, yyyy').format(parsed);
}

/// Rounded product avatar with loading spinner and broken-image fallback.
class MarketProductAvatar extends StatelessWidget {
  final String imageUrl;
  final double size;
  final Color backgroundColor;
  final double borderRadius;

  /// When false the frame stays empty until the picture fades in.
  final bool showLoadingSpinner;

  const MarketProductAvatar({
    super.key,
    required this.imageUrl,
    required this.backgroundColor,
    this.size = 64,
    this.borderRadius = 10,
    this.showLoadingSpinner = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: MarketTheme.borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(math.max(4, borderRadius - 3)),
        child:
            imageUrl.isEmpty
                ? const Icon(
                  Icons.inventory_2_outlined,
                  color: Colors.grey,
                  size: 30,
                )
                : CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder:
                      (context, url) =>
                          showLoadingSpinner
                              ? const Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                              : const SizedBox.shrink(),
                  errorWidget:
                      (context, url, error) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 30,
                          color: Colors.grey,
                        ),
                      ),
                ),
      ),
    );
  }
}

/// Compact pill displaying a product's Minecraft tag.
class MarketTagBadge extends StatelessWidget {
  final String tag;
  final Color backgroundColor;
  final Color textColor;

  const MarketTagBadge({
    super.key,
    required this.tag,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Marks a listing that has nothing left to buy or sell.
class MarketSoldOutBadge extends StatelessWidget {
  final bool isSell;

  const MarketSoldOutBadge({super.key, required this.isSell});

  @override
  Widget build(BuildContext context) {
    return MarketTagBadge(
      tag: isSell ? 'Sold out' : 'Fulfilled',
      backgroundColor: MarketTheme.warningAmberLight,
      textColor: MarketTheme.warningAmber,
    );
  }
}

/// Small player avatar + name chip used on tiles and dialogs.
class MarketPlayerChip extends StatelessWidget {
  final String roleLabel;
  final String playerName;
  final String avatarUrl;

  const MarketPlayerChip({
    super.key,
    required this.roleLabel,
    required this.playerName,
    required this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = playerName.isNotEmpty ? playerName : 'Unknown Player';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(
          child: SizedBox(
            width: 18,
            height: 18,
            child:
                avatarUrl.isEmpty
                    ? Icon(Icons.person, size: 15, color: Colors.grey[600])
                    : CachedNetworkImage(
                      imageUrl: avatarUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(color: Colors.grey[200]),
                      errorWidget:
                          (context, url, error) => Icon(
                            Icons.person,
                            size: 15,
                            color: Colors.grey[600],
                          ),
                    ),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$roleLabel: $displayName',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Shared list-tile shell for buy and sell market product listings.
class MarketProductListTileShell extends StatelessWidget {
  final MarketListing listing;
  final String playerRoleLabel;
  final String quantityLabel;
  final Color accentColor;
  final Color lightTintColor;
  final Color darkAccentColor;
  final VoidCallback onTap;
  final Widget? extraBadge;

  const MarketProductListTileShell({
    super.key,
    required this.listing,
    required this.playerRoleLabel,
    required this.quantityLabel,
    required this.accentColor,
    required this.lightTintColor,
    required this.darkAccentColor,
    required this.onTap,
    this.extraBadge,
  });

  Product get product => listing.product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: lightTintColor.withValues(alpha: 0.45),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MarketTheme.borderColor),
              boxShadow: const [
                BoxShadow(
                  color: MarketTheme.cardShadow,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _fadeIfSoldOut(
                  MarketProductAvatar(
                    imageUrl: product.marketItem.avatarUrl,
                    backgroundColor: lightTintColor,
                    size: 64,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: _buildMiddleDetails()),
                const SizedBox(width: 16),
                _fadeIfSoldOut(_buildTrailingSummary()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fadeIfSoldOut(Widget child) =>
      product.isSoldOut ? Opacity(opacity: 0.45, child: child) : child;

  Widget _buildMiddleDetails() {
    final usualPrice = listing.usualPrice;
    final percentFromUsual = listing.percentFromUsual;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              product.name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color:
                    product.isSoldOut ? Colors.grey[600] : MarketTheme.textDark,
              ),
            ),
            if (listing.isOwn)
              MarketTagBadge(
                tag: 'Your listing',
                backgroundColor: darkAccentColor,
                textColor: Colors.white,
              ),
            if (product.isSoldOut) MarketSoldOutBadge(isSell: product.isSell),
            if (product.marketItem.minecraftTag.isNotEmpty)
              MarketTagBadge(
                tag: product.marketItem.minecraftTag,
                backgroundColor: lightTintColor,
                textColor: darkAccentColor,
              ),
          ],
        ),
        if (product.description.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            product.description,
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MarketPlayerChip(
              roleLabel: playerRoleLabel,
              playerName: product.player.name,
              avatarUrl: product.player.avatarUrl,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule, size: 14, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  'Posted ${formatListingTimestamp(product.createdAt)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            if (usualPrice != null && percentFromUsual != null)
              UsualPriceBadge(
                usualPrice: usualPrice,
                percentDifference: percentFromUsual,
                isBuying: product.isSell,
              ),
            if (extraBadge != null) extraBadge!,
          ],
        ),
      ],
    );
  }

  Widget _buildTrailingSummary() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        MarketListingPrice(listing: listing, color: darkAccentColor),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: MarketTheme.borderColor),
              ),
              child: Text(
                '$quantityLabel: ${product.quantity}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: accentColor),
          ],
        ),
      ],
    );
  }
}

/// Hours of price data each time-range option represents.
/// Each [PriceVsTime] is a 1-hour average, so 24 entries = 1 day.
enum _PriceTimeRange {
  oneDay('1D', 24),
  fiveDays('5D', 24 * 5),
  oneMonth('1M', 24 * 30),
  sixMonths('6M', 24 * 180),
  oneYear('1Y', 24 * 365),
  allTime('All', -1);

  const _PriceTimeRange(this.label, this.hours);

  final String label;

  /// Number of hourly data-points to display. -1 means show everything.
  final int hours;
}

/// Price history chart backed by [SupabaseHelper.inventory.getMarketItemPriceHistory]
/// and [Linegraph1Widget] with time-range scaling and shimmer loading.
class MarketPriceHistoryChart extends StatefulWidget {
  final MarketItem marketItem;
  final Color accentColor;
  final Future<List<PriceVsTime>>? priceHistoryFuture;

  const MarketPriceHistoryChart({
    super.key,
    required this.marketItem,
    this.accentColor = MarketTheme.diamondBlue,
    this.priceHistoryFuture,
  });

  @override
  State<MarketPriceHistoryChart> createState() =>
      _MarketPriceHistoryChartState();
}

class _MarketPriceHistoryChartState extends State<MarketPriceHistoryChart> {
  late Future<List<PriceVsTime>> _priceHistoryFuture;
  _PriceTimeRange _selectedRange = _PriceTimeRange.oneMonth;

  @override
  void initState() {
    super.initState();
    _priceHistoryFuture = _resolvePriceHistoryFuture();
  }

  @override
  void didUpdateWidget(covariant MarketPriceHistoryChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.marketItem.id != widget.marketItem.id ||
        oldWidget.priceHistoryFuture != widget.priceHistoryFuture) {
      _priceHistoryFuture = _resolvePriceHistoryFuture();
    }
  }

  Future<List<PriceVsTime>> _resolvePriceHistoryFuture() {
    return widget.priceHistoryFuture ?? _getPriceHistory();
  }

  Future<List<PriceVsTime>> _getPriceHistory() async {
    final response = await SupabaseHelper.inventory.getMarketItemPriceHistory(
      widget.marketItem.id,
    );
    return response ?? [];
  }

  List<PriceVsTime> _applyTimeRange(List<PriceVsTime> all) {
    if (all.isEmpty || _selectedRange == _PriceTimeRange.allTime) return all;

    final cutoff = DateTime.now().subtract(
      Duration(hours: _selectedRange.hours),
    );

    return all.where((p) => p.time.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTimeRangeSelector(),
        const SizedBox(height: 12),
        Container(
          height: 280,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: MarketTheme.borderColor),
            boxShadow: const [
              BoxShadow(
                color: Color.fromARGB(20, 0, 0, 0),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: FutureBuilder<List<PriceVsTime>>(
            future: _priceHistoryFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildChartShimmer();
              }
              if (snapshot.hasError) {
                return _buildChartError();
              }

              final data = _applyTimeRange(snapshot.data ?? []);

              if (data.isEmpty) {
                return _buildChartEmpty();
              }

              return Linegraph1Widget(
                title: 'Price History',
                subtitle: widget.marketItem.name,
                data: data,
                xAxisLabel: 'Date',
                yAxisLabel: 'Price (\$)',
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimeRangeSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children:
          _PriceTimeRange.values.map((range) {
            final isSelected = range == _selectedRange;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(
                label: Text(
                  range.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : MarketTheme.textDark,
                  ),
                ),
                selected: isSelected,
                selectedColor: widget.accentColor,
                backgroundColor: Colors.grey[100],
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onSelected: (_) {
                  setState(() {
                    _selectedRange = range;
                  });
                },
              ),
            );
          }).toList(),
    );
  }

  Widget _buildChartError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: Colors.red[300], size: 36),
          const SizedBox(height: 8),
          Text(
            'Error fetching price history',
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildChartEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.show_chart, color: Colors.grey[300], size: 36),
          const SizedBox(height: 8),
          Text(
            'No price data for this range',
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildChartShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[200]!,
      highlightColor: Colors.grey[50]!,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 140,
              height: 16,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      5,
                      (_) => Container(
                        width: 30,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(10, (i) {
                        final height = 40.0 + (i % 3) * 30.0 + (i * 7 % 50);
                        return Container(
                          width: 16,
                          height: height,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                5,
                (_) => Container(
                  width: 36,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared product summary block displayed at the top of market dialogs.
class MarketDialogProductSummary extends StatelessWidget {
  final Product product;
  final String playerRoleLabel;
  final String quantityLabel;
  final Color lightTintColor;
  final Color darkAccentColor;

  const MarketDialogProductSummary({
    super.key,
    required this.product,
    required this.playerRoleLabel,
    required this.quantityLabel,
    required this.lightTintColor,
    required this.darkAccentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MarketProductAvatar(
              imageUrl: product.marketItem.avatarUrl,
              backgroundColor: lightTintColor,
              size: 86,
              borderRadius: 12,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarketTagBadge(
                    tag: product.marketItem.minecraftTag,
                    backgroundColor: lightTintColor,
                    textColor: darkAccentColor,
                  ),
                  const SizedBox(height: 10),
                  _detailRow(
                    'Unit Price',
                    formatMarketCurrency(product.price),
                    valueColor: darkAccentColor,
                  ),
                  const SizedBox(height: 6),
                  _detailRow(quantityLabel, '${product.quantity}'),
                  const SizedBox(height: 6),
                  _detailRow(
                    playerRoleLabel,
                    product.player.name.isNotEmpty
                        ? product.player.name
                        : 'Unknown Player',
                  ),
                  const SizedBox(height: 6),
                  _detailRow(
                    'Posted',
                    formatListingTimestamp(product.createdAt),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (product.description.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 248, 248, 248),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MarketTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Description',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: MarketTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor ?? MarketTheme.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared modal frame for market listing dialogs with header, scrollable body,
/// and an async-guarded primary action button.
class MarketDialogFrame extends StatefulWidget {
  final String title;
  final String badgeLabel;
  final Color accentColor;
  final Color lightTintColor;
  final Color darkAccentColor;
  final List<Widget> bodyChildren;
  final String actionLabel;
  final IconData actionIcon;
  final bool isActionEnabled;
  final Future<void> Function() onCompleteAction;

  /// Why the action failed. Shown above the buttons, so it is never scrolled
  /// out of view.
  final String? errorMessage;

  const MarketDialogFrame({
    super.key,
    required this.title,
    required this.badgeLabel,
    required this.accentColor,
    required this.lightTintColor,
    required this.darkAccentColor,
    required this.bodyChildren,
    required this.actionLabel,
    required this.actionIcon,
    this.isActionEnabled = true,
    required this.onCompleteAction,
    this.errorMessage,
  });

  @override
  State<MarketDialogFrame> createState() => _MarketDialogFrameState();
}

class _MarketDialogFrameState extends State<MarketDialogFrame> {
  bool _isSubmitting = false;

  Future<void> _handleActionPressed() async {
    if (_isSubmitting || !widget.isActionEnabled) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onCompleteAction();
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Stay open until the request finishes, so its result is shown.
      canPop: !_isSubmitting,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: widget.bodyChildren,
                  ),
                ),
              ),
              if (widget.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: InlineErrorMessage(message: widget.errorMessage!),
                ),
              _buildFooter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: widget.lightTintColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
        border: Border(
          bottom: BorderSide(color: widget.accentColor.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: MarketTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: widget.accentColor),
                  ),
                  child: Text(
                    widget.badgeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: widget.darkAccentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
            color: MarketTheme.textDark,
            tooltip: 'Close',
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final bool canSubmit = widget.isActionEnabled && !_isSubmitting;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        border: Border(
          top: BorderSide(color: widget.lightTintColor, width: 1.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey[700],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: canSubmit ? _handleActionPressed : null,
            icon:
                _isSubmitting
                    ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                    : Icon(widget.actionIcon, size: 18),
            label: Text(widget.actionLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.darkAccentColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              disabledForegroundColor: Colors.grey[600],
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Synchronized slider + text field for choosing a buy or sell quantity.
class MarketQuantitySelector extends StatefulWidget {
  final String title;
  final String totalLabel;
  final int maxQuantity;
  final int quantity;
  final double unitPrice;
  final Color accentColor;
  final Color lightTintColor;
  final Color darkAccentColor;
  final String disabledMessage;
  final ValueChanged<int> onQuantityChanged;

  const MarketQuantitySelector({
    super.key,
    required this.title,
    required this.totalLabel,
    required this.maxQuantity,
    required this.quantity,
    required this.unitPrice,
    required this.accentColor,
    required this.lightTintColor,
    required this.darkAccentColor,
    required this.disabledMessage,
    required this.onQuantityChanged,
  });

  @override
  State<MarketQuantitySelector> createState() => _MarketQuantitySelectorState();
}

class _MarketQuantitySelectorState extends State<MarketQuantitySelector> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  bool get _isEnabled => widget.maxQuantity > 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: _isEnabled ? widget.quantity.toString() : '0',
    );
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant MarketQuantitySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxQuantity != widget.maxQuantity ||
        oldWidget.quantity != widget.quantity) {
      final String targetText = _isEnabled ? widget.quantity.toString() : '0';
      if (_controller.text != targetText && !_focusNode.hasFocus) {
        _controller.text = targetText;
      } else if (!_isEnabled && _controller.text != '0') {
        _controller.text = '0';
      }
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _normalizeFieldText();
    }
  }

  void _normalizeFieldText() {
    if (!_isEnabled) {
      _controller.text = '0';
      return;
    }
    final parsed = int.tryParse(_controller.text);
    final clamped =
        (parsed == null || parsed < 1)
            ? 1
            : math.min(parsed, widget.maxQuantity);
    _setControllerText(clamped.toString());
    if (clamped != widget.quantity) {
      widget.onQuantityChanged(clamped);
    }
  }

  void _setControllerText(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _onSliderChanged(double rawValue) {
    if (!_isEnabled) return;
    final int next = rawValue.round().clamp(1, widget.maxQuantity);
    _setControllerText(next.toString());
    if (next != widget.quantity) {
      widget.onQuantityChanged(next);
    }
  }

  void _onTextChanged(String rawValue) {
    if (!_isEnabled || rawValue.isEmpty) return;
    final parsed = int.tryParse(rawValue);
    if (parsed == null) return;

    if (parsed > widget.maxQuantity) {
      _setControllerText(widget.maxQuantity.toString());
      if (widget.maxQuantity != widget.quantity) {
        widget.onQuantityChanged(widget.maxQuantity);
      }
      return;
    }

    if (parsed >= 1 && parsed != widget.quantity) {
      widget.onQuantityChanged(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int clampedQty =
        _isEnabled ? widget.quantity.clamp(1, widget.maxQuantity) : 0;
    final double totalAmount = clampedQty * widget.unitPrice;

    // Ensure Slider always receives min < max to avoid 0/0 division when maxQuantity <= 1.
    final double sliderMin = widget.maxQuantity > 1 ? 1.0 : 0.0;
    final double sliderMax =
        widget.maxQuantity > 1 ? widget.maxQuantity.toDouble() : 1.0;
    final double sliderValue =
        _isEnabled ? clampedQty.toDouble().clamp(sliderMin, sliderMax) : 0.0;
    final int sliderDivisions =
        widget.maxQuantity > 1 ? widget.maxQuantity - 1 : 1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MarketTheme.borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(20, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color:
                      _isEnabled ? widget.lightTintColor : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.tune,
                  color: _isEnabled ? widget.darkAccentColor : Colors.grey[500],
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: MarketTheme.textDark,
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.totalLabel,
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),
                  Text(
                    formatMarketCurrency(totalAmount),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color:
                          _isEnabled
                              ? widget.darkAccentColor
                              : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: widget.accentColor,
              inactiveTrackColor: widget.lightTintColor,
              thumbColor: widget.darkAccentColor,
              overlayColor: widget.accentColor.withValues(alpha: 0.2),
              disabledActiveTrackColor: Colors.grey[300],
              disabledInactiveTrackColor: Colors.grey[200],
              disabledThumbColor: Colors.grey[400],
              valueIndicatorColor: widget.darkAccentColor,
              valueIndicatorTextStyle: const TextStyle(color: Colors.white),
            ),
            child: Slider(
              value: sliderValue,
              min: sliderMin,
              max: sliderMax,
              divisions: sliderDivisions,
              label: _isEnabled ? 'x$clampedQty' : '0',
              onChanged: _isEnabled ? _onSliderChanged : null,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isEnabled ? 'Min: 1' : 'Min: 0',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: _isEnabled,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: _onTextChanged,
                  onSubmitted: (_) => _normalizeFieldText(),
                  decoration: InputDecoration(
                    hintText: 'Quantity',
                    prefixText: 'x',
                    filled: true,
                    fillColor:
                        _isEnabled
                            ? const Color.fromARGB(255, 248, 248, 248)
                            : Colors.grey[100],
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: MarketTheme.borderColor,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: MarketTheme.borderColor,
                      ),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: widget.accentColor,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                'Max: ${widget.maxQuantity}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ),
          if (!_isEnabled) ...[
            const SizedBox(height: 10),
            Text(
              widget.disabledMessage,
              style: TextStyle(
                fontSize: 12,
                color: Colors.red[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
