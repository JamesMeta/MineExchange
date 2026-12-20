import 'package:economycraft/classes/server_rules_info.dart';
import 'package:economycraft/common_widgets/base_screen_widget.dart';
import 'package:economycraft/common_widgets/server_rules_info_widget.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Server rules and pack information, the same content new players agree to
/// during account setup.
class ServerInfoScreen extends StatelessWidget {
  const ServerInfoScreen({super.key});

  static const double _maxContentWidth = 820;

  @override
  Widget build(BuildContext context) {
    return BaseScreenWidget(
      appBarTitle: const Text(
        'Server Info',
        style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: _buildContentCard(),
          ),
        ),
      ),
    );
  }

  Widget _buildContentCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPackHeader(),
          const SizedBox(height: 24),
          ServerRulesInfoWidget(rules: serverRules, info: serverInfo),
        ],
      ),
    );
  }

  Widget _buildPackHeader() {
    return Column(
      children: [
        Text(
          serverInfo['packName'] ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'by ${serverInfo['author']}  •  ${serverInfo['publisher']}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
