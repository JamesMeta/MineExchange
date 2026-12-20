import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Server info sections followed by the numbered server rules.
///
/// Renders every entry in [rules] and every non-metadata entry in [info], so
/// new rules or info sections only need to be added to those maps.
class ServerRulesInfoWidget extends StatelessWidget {
  final Map<int, String> rules;
  final Map<String, String> info;

  const ServerRulesInfoWidget({
    super.key,
    required this.rules,
    required this.info,
  });

  /// Info keys describing the pack itself rather than readable sections.
  static const Set<String> _metadataInfoKeys = {
    'packName',
    'publisher',
    'author',
    'version',
  };

  /// Preferred headings for known info keys; unknown keys get a generated one.
  static const Map<String, String> _infoSectionTitles = {
    'serverDescription': 'About BisRope Servers',
    'description': 'About This Pack',
    'disclaimer': 'Disclaimer',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._buildInfoSections(),
        _buildSectionHeading('Server Rules'),
        ..._buildRuleTiles(),
      ],
    );
  }

  // ── Info sections ──────────────────────────────────────────────────────────

  List<Widget> _buildInfoSections() {
    final sections = info.entries.where(
      (entry) => !_metadataInfoKeys.contains(entry.key),
    );

    return [
      for (final entry in sections) ...[
        _buildSectionHeading(_infoSectionTitle(entry.key)),
        Text(
          entry.value,
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 18),
      ],
    ];
  }

  /// Uses a known heading, otherwise converts camelCase keys to Title Case.
  String _infoSectionTitle(String key) {
    final knownTitle = _infoSectionTitles[key];
    if (knownTitle != null) return knownTitle;

    final spaced = key.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    );
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  // ── Rules ──────────────────────────────────────────────────────────────────

  List<Widget> _buildRuleTiles() {
    final sortedRules =
        rules.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

    return [
      for (final rule in sortedRules) _buildRuleTile(rule.key, rule.value),
    ];
  }

  /// Bolds the rule's short title when written as "Title: details".
  Widget _buildRuleTile(int number, String text) {
    final separatorIndex = text.indexOf(':');
    final hasTitle = separatorIndex > 0 && separatorIndex < 60;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.diamondBlueLight,
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.diamondBlueDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textPrimary,
                ),
                children: [
                  if (hasTitle)
                    TextSpan(
                      text: text.substring(0, separatorIndex + 1),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  TextSpan(
                    text: hasTitle ? text.substring(separatorIndex + 1) : text,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: AppColors.diamondBlueDark,
        ),
      ),
    );
  }
}
