import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The reputation changes one citizen has caused for the colony, with their
/// net total. Loads them itself and reloads when [userId] changes.
class CitizenReputationList extends StatefulWidget {
  final int userId;

  /// Loads the citizen's events, newest first, or null if loading failed.
  final Future<List<ReputationEvent>?> Function(int userId) loadEvents;

  const CitizenReputationList({
    super.key,
    required this.userId,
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
    _eventsFuture = widget.loadEvents(widget.userId);
  }

  @override
  void didUpdateWidget(covariant CitizenReputationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _eventsFuture = widget.loadEvents(widget.userId);
      _showAll = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReputationEvent>?>(
      future: _eventsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final events = snapshot.data;
        if (snapshot.hasError || events == null) {
          return _buildNote('Could not load reputation history.');
        }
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
          Icon(
            _iconFor(event.category),
            size: 16,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              event.description.isEmpty
                  ? _labelFor(event.category)
                  : event.description,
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
              _formatDelta(event.delta),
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

  IconData _iconFor(ReputationCategory category) {
    return switch (category) {
      ReputationCategory.loan => Icons.request_quote_outlined,
      ReputationCategory.pricing => Icons.sell_outlined,
      ReputationCategory.order => Icons.local_shipping_outlined,
      ReputationCategory.admin => Icons.gavel_outlined,
      ReputationCategory.other => Icons.circle_outlined,
    };
  }

  String _labelFor(ReputationCategory category) {
    return switch (category) {
      ReputationCategory.loan => 'Loan',
      ReputationCategory.pricing => 'Pricing',
      ReputationCategory.order => 'Order',
      ReputationCategory.admin => 'Admin adjustment',
      ReputationCategory.other => 'Reputation change',
    };
  }
}
