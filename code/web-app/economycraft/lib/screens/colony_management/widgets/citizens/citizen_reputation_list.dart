import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The reputation changes one citizen has caused for the colony, with their
/// net total. Loads them itself, and again when given a different or reloaded
/// [citizen].
class CitizenReputationList extends StatefulWidget {
  final ColonyCitizen citizen;

  /// Loads the citizen's events, newest first, or null if loading failed.
  final Future<List<ReputationEvent>?> Function(int userId) loadEvents;

  const CitizenReputationList({
    super.key,
    required this.citizen,
    required this.loadEvents,
  });

  @override
  State<CitizenReputationList> createState() => _CitizenReputationListState();
}

class _CitizenReputationListState extends State<CitizenReputationList> {
  static const int _collapsedEventCount = 5;
  static final _dateFormat = DateFormat('MMM d');

  late Future<List<ReputationEvent>?> _eventsFuture;
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _eventsFuture = widget.loadEvents(widget.citizen.player.id);
  }

  @override
  void didUpdateWidget(covariant CitizenReputationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.citizen == widget.citizen) return;
    _eventsFuture = widget.loadEvents(widget.citizen.player.id);
    if (oldWidget.citizen.player.id != widget.citizen.player.id) {
      _showAll = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureContent<List<ReputationEvent>>(
      // So one citizen's events are never shown while another's load.
      key: ValueKey(widget.citizen.player.id),
      future: _eventsFuture,
      skeleton: const SkeletonShimmer(
        child: ListSkeleton(rowCount: 3, rowHeight: 28, avatarSize: 16),
      ),
      error: _buildNote('Could not load reputation history.'),
      builder: (context, events) {
        if (events.isEmpty) {
          return _buildNote('No reputation changes caused by this citizen.');
        }
        return _buildEvents(events);
      },
    );
  }

  Widget _buildEvents(List<ReputationEvent> events) {
    final netChange = events.fold<int>(0, (total, e) => total + e.delta);
    final visibleEvents =
        _showAll ? events : events.take(_collapsedEventCount).toList();
    final hiddenCount = events.length - visibleEvents.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildNetChange(netChange),
        const SizedBox(height: 8),
        for (final event in visibleEvents) _buildEventRow(event),
        if (hiddenCount > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => setState(() => _showAll = true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.diamondBlueDark,
              ),
              child: Text('Show $hiddenCount more'),
            ),
          ),
      ],
    );
  }

  Widget _buildNetChange(int netChange) {
    final colorTheme =
        netChange < 0 ? AppColorThemes.error : AppColorThemes.emerald;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorTheme.light,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Net effect on colony',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Text(
            _formatDelta(netChange),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colorTheme.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventRow(ReputationEvent event) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(event.category.icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              event.summary,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _dateFormat.format(event.createdAt.toLocal()),
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 40,
            child: Text(
              event.deltaLabel,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color:
                    event.isPositive
                        ? AppColors.emeraldGreenDark
                        : AppColors.errorRedDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNote(String message) {
    return Text(message, style: const TextStyle(color: AppColors.textMuted));
  }

  String _formatDelta(int delta) => delta > 0 ? '+$delta' : '$delta';
}
