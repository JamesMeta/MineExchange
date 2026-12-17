import 'package:cached_network_image/cached_network_image.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Square tile showing the market item an order is for.
class OrderItemImage extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const OrderItemImage({super.key, required this.imageUrl, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.diamondBlueLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: _buildImage(),
    );
  }

  Widget _buildImage() {
    final url = imageUrl;
    if (url == null || url.isEmpty) return _buildFallbackIcon();

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.contain,
      placeholder:
          (context, url) => const Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      errorWidget: (context, url, error) => _buildFallbackIcon(),
    );
  }

  Widget _buildFallbackIcon() {
    return Icon(
      Icons.inventory_2_outlined,
      size: size * 0.5,
      color: AppColors.diamondBlueDark,
    );
  }
}
