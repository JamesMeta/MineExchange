import 'package:economycraft/classes/modals/inventory_item.dart';
import 'package:economycraft/screens/inventory/widgets/inventory_item_image.dart';
import 'package:flutter/material.dart';

class InventoryItemGridTile extends StatelessWidget {
  final InventoryItem inventoryItem;
  final VoidCallback? onTap;

  const InventoryItemGridTile({
    super.key,
    required this.inventoryItem,
    this.onTap,
  });

  // ── Design Constants ────────────────────────────────────────────────────

  static const Color _accentTealLight = Color.fromARGB(255, 229, 255, 252);
  static const Color _textDark = Color.fromARGB(255, 50, 50, 50);
  static const double _notOwnedOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        hoverColor: _accentTealLight,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color.fromARGB(255, 220, 220, 220)),
            boxShadow: const [
              BoxShadow(
                color: Color.fromARGB(20, 0, 0, 0),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            // Faded when the player owns none
            child: Opacity(
              opacity: inventoryItem.quantity > 0 ? 1 : _notOwnedOpacity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildAvatar(),
                  const SizedBox(height: 8),
                  _buildName(),
                  const SizedBox(height: 2),
                  _buildMinecraftTag(),
                  const SizedBox(height: 6),
                  _buildQuantityBadge(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Avatar ────────────────────────────────────────────────────────────────

  Widget _buildAvatar() {
    return Expanded(
      child: InventoryItemImage(imageUrl: inventoryItem.marketItem.avatarUrl),
    );
  }

  // ── Name ──────────────────────────────────────────────────────────────────

  Widget _buildName() {
    return Text(
      inventoryItem.marketItem.name,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: _textDark,
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  // ── Minecraft Tag ─────────────────────────────────────────────────────────

  Widget _buildMinecraftTag() {
    return Text(
      inventoryItem.marketItem.minecraftTag,
      style: TextStyle(
        fontSize: 10,
        color: Colors.grey[500],
        fontStyle: FontStyle.italic,
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  // ── Quantity Badge ────────────────────────────────────────────────────────

  Widget _buildQuantityBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _accentTealLight,
        borderRadius: BorderRadius.circular(8),
      ),
      // Shrinks long amounts, because a cut-off one reads as a smaller amount
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'x${inventoryItem.quantity}',
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color.fromARGB(255, 0, 150, 136),
          ),
        ),
      ),
    );
  }
}
