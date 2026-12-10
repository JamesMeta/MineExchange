import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Large clickable card with a background image, used for the welcome choices.
class SetupChoiceCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String backgroundImagePath;
  final Color accentColor;
  final VoidCallback onTap;

  const SetupChoiceCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.backgroundImagePath,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: accentColor, width: 2),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backgroundImagePath, fit: BoxFit.cover),
          _buildGradientOverlay(),
          _buildContent(),
          // InkWell sits on top so the ripple covers the image.
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              splashColor: accentColor.withValues(alpha: 0.25),
              hoverColor: AppColors.surfaceWhite.withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientOverlay() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.fromARGB(40, 0, 0, 0), Color.fromARGB(210, 0, 0, 0)],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.9),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.surfaceWhite, size: 28),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.surfaceWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: AppColors.surfaceWhite.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
