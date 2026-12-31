import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Picture of an inventory item, or an icon when it has none or it fails to
/// load.
class InventoryItemImage extends StatelessWidget {
  final String imageUrl;

  const InventoryItemImage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return _buildIcon(Icons.inventory_2_outlined);

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      placeholder:
          (context, url) => const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      errorWidget:
          (context, url, error) => _buildIcon(Icons.broken_image_outlined),
    );
  }

  Widget _buildIcon(IconData icon) {
    return Center(child: Icon(icon, size: 40, color: Colors.grey));
  }
}
