import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Explains how the orders screen and automatic fulfillment work.
class OrdersHowItWorksDialog extends StatelessWidget {
  const OrdersHowItWorksDialog({super.key});

  static const List<_HowItWorksSection> _sections = [
    _HowItWorksSection(
      icon: Icons.swap_horiz,
      title: 'Purchases and sales',
      body:
          'Use the switch at the top to flip between orders you bought '
          '(Purchases) and orders other players placed on your listings '
          '(Sales). Tap any order to see its full details.',
    ),
    _HowItWorksSection(
      icon: Icons.bolt,
      title: 'Automatic fulfillment',
      body:
          'When automatic order fulfillment is on, a backend system checks '
          'a few times per minute whether your orders can be completed. Sell '
          'orders need the items in your inventory and buy orders need the '
          'cash in your wallet. Leaving it on is recommended.',
    ),
    _HowItWorksSection(
      icon: Icons.local_shipping,
      title: 'Delivering manually',
      body:
          'If automatic fulfillment is off you must deliver each sale '
          'yourself. Each sale shows how many of the item you hold, and the '
          'Deliver button unlocks once you have enough. Delivering moves the '
          'items from your inventory to the buyer.',
    ),
    _HowItWorksSection(
      icon: Icons.inventory,
      title: 'Marking orders received',
      body:
          'Once a seller delivers, mark the purchase as received. Your '
          'current amount of that item is shown to help you check. If it is '
          'lower than what you ordered, you have most likely withdrawn some '
          'already. Delivered orders you do not acknowledge are closed '
          'automatically at the deadline and marked complete.',
    ),
    _HowItWorksSection(
      icon: Icons.cancel_outlined,
      title: 'Cancelling',
      body:
          'Buyers and sellers can cancel an order while it is still waiting '
          'for delivery. Once the items have been delivered the order can no '
          'longer be cancelled.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      icon: const Icon(
        Icons.help_outline,
        color: AppColors.diamondBlueDark,
        size: 32,
      ),
      title: const Text(
        'How orders work',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: _sections.map(_buildSection).toList(),
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => context.pop(),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.diamondBlueDark,
            foregroundColor: Colors.white,
          ),
          child: const Text('Got it'),
        ),
      ],
    );
  }

  Widget _buildSection(_HowItWorksSection section) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.diamondBlueLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              section.icon,
              size: 18,
              color: AppColors.diamondBlueDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  section.body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksSection {
  final IconData icon;
  final String title;
  final String body;

  const _HowItWorksSection({
    required this.icon,
    required this.title,
    required this.body,
  });
}
