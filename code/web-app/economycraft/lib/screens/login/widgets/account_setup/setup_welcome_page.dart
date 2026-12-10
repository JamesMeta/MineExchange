import 'package:economycraft/screens/login/widgets/account_setup/setup_choice_card.dart';
import 'package:economycraft/screens/login/widgets/account_setup/setup_page_card.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Page 1: welcome message and the "have you played before?" choice.
class SetupWelcomePage extends StatelessWidget {
  final String packName;
  final String author;
  final String publisher;
  final String returningPlayerImagePath;
  final String newPlayerImagePath;

  /// Called with true when the user has played an official BisRope pack before.
  final ValueChanged<bool> onExperienceSelected;

  const SetupWelcomePage({
    super.key,
    required this.packName,
    required this.author,
    required this.publisher,
    required this.returningPlayerImagePath,
    required this.newPlayerImagePath,
    required this.onExperienceSelected,
  });

  static const double _wideLayoutBreakpoint = 760;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildWelcomeHeader(),
              const SizedBox(height: 20),
              Expanded(child: _buildChoiceCards()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          const Text(
            'WELCOME TO',
            style: TextStyle(
              fontSize: 13,
              letterSpacing: 1.4,
              fontWeight: FontWeight.bold,
              color: AppColors.diamondBlueDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            packName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'by $author  •  $publisher',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Let\'s get your account set up. First, have you played an '
            'Official BisRope Modpack before?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          const SetupNoReturnNotice(),
        ],
      ),
    );
  }

  Widget _buildChoiceCards() {
    final newPlayerCard = SetupChoiceCard(
      title: 'I\'m New Here',
      description:
          'I have never played an Official BisRope Modpack. Walk me through '
          'the server rules and information first.',
      icon: Icons.explore_outlined,
      backgroundImagePath: newPlayerImagePath,
      accentColor: AppColors.emeraldGreenDark,
      onTap: () => onExperienceSelected(false),
    );
    final returningPlayerCard = SetupChoiceCard(
      title: 'I\'ve Played Before',
      description:
          'I have played an Official BisRope Modpack before and know how '
          'things work. Skip ahead to my account details.',
      icon: Icons.history_edu_outlined,
      backgroundImagePath: returningPlayerImagePath,
      accentColor: AppColors.diamondBlueDark,
      onTap: () => onExperienceSelected(true),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
        return Flex(
          direction: isWide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: newPlayerCard),
            SizedBox(width: isWide ? 20 : 0, height: isWide ? 0 : 16),
            Expanded(child: returningPlayerCard),
          ],
        );
      },
    );
  }
}
