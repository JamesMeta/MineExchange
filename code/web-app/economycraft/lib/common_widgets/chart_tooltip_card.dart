import 'package:economycraft/common_widgets/chart_legend_item.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// What a chart's tooltip shows: usually the date, a line per series and any
/// notes about that date.
class ChartTooltipContent {
  final String title;
  final List<ChartLegendItem> lines;
  final List<String> notes;

  const ChartTooltipContent({
    required this.title,
    required this.lines,
    this.notes = const [],
  });
}

class ChartTooltipCard extends StatelessWidget {
  static const double _maxWidth = 280;
  static const int _maxNotes = 4;

  final ChartTooltipContent content;

  const ChartTooltipCard({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    final hiddenNotes = content.notes.length - _maxNotes;

    return Container(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowMedium, blurRadius: 8),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            content.title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          for (final line in content.lines) ...[
            const SizedBox(height: 4),
            line,
          ],
          for (final note in content.notes.take(_maxNotes)) ...[
            const SizedBox(height: 6),
            _buildNote(note),
          ],
          if (hiddenNotes > 0) ...[
            const SizedBox(height: 6),
            _buildNote('and $hiddenNotes more'),
          ],
        ],
      ),
    );
  }

  Widget _buildNote(String note) {
    return Text(
      note,
      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    );
  }
}
