import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Explains one of the Policy tab's tools, then lists advice for trends the
/// owner may be seeing.
class PolicyHelpDialog extends StatelessWidget {
  final PolicyHelpTopic topic;

  const PolicyHelpDialog({super.key, required this.topic});

  /// Opens the help for [topic].
  static Future<void> show(BuildContext context, PolicyHelpTopic topic) {
    return showDialog<void>(
      context: context,
      builder: (_) => PolicyHelpDialog(topic: topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceWhite,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: topic.colorTheme.light,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(topic.icon, size: 20, color: topic.colorTheme.dark),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(topic.title)),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final section in topic.sections) ...[
              _buildSection(section),
              const SizedBox(height: 16),
            ],
            const Text(
              'Advice',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            for (final tip in topic.tips) _buildTip(tip),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got it'),
        ),
      ],
    );
  }

  Widget _buildSection(PolicyHelpSection section) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.heading,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          section.body,
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// "If you notice …" with the advice beneath it.
  Widget _buildTip(PolicyHelpTip tip) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.trending_up, size: 18, color: topic.colorTheme.dark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'If you notice: ${tip.trend}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Text(
              'Try: ${tip.advice}',
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
