import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_content.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_help_dialog.dart';
import 'package:flutter/material.dart';

/// A small "How … works" link that opens the help for [topic].
class PolicyHelpLink extends StatelessWidget {
  final PolicyHelpTopic topic;
  final String label;

  const PolicyHelpLink({super.key, required this.topic, required this.label});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => PolicyHelpDialog.show(context, topic),
        icon: const Icon(Icons.help_outline, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: topic.colorTheme.dark,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}
