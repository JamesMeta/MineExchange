import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A colony's avatar in a rounded frame, or a city icon if it has none or it
/// can't be loaded.
class ColonyAvatar extends StatelessWidget {
  static const double _borderWidth = 2;

  final String avatarUrl;

  /// Width and height of the picture, inside the frame.
  final double size;

  const ColonyAvatar({super.key, required this.avatarUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    final cornerRadius = size / 6;
    final fallback = Container(
      width: size,
      height: size,
      color: AppColors.diamondBlueLight,
      child: Icon(
        Icons.location_city,
        size: size / 2,
        color: AppColors.diamondBlueDark,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cornerRadius + _borderWidth),
        border: Border.all(color: AppColors.diamondBlue, width: _borderWidth),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cornerRadius),
        child:
            avatarUrl.isEmpty
                ? fallback
                : Image.network(
                  avatarUrl,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
      ),
    );
  }
}
