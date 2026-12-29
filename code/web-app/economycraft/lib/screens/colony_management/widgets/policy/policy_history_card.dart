import 'package:economycraft/classes/modals/colony_policy_event.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/common_widgets/list_skeleton.dart';
import 'package:economycraft/common_widgets/loading_transition.dart';
import 'package:economycraft/common_widgets/reloading_fade.dart';
import 'package:economycraft/common_widgets/skeleton_shimmer.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_event_tile.dart';
import 'package:economycraft/screens/colony_management/widgets/policy/policy_history_filter.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Loads one page of the colony's policy events, newest first: up to [limit]
/// events after skipping [offset], limited to [types] (every type when
/// null). Resolves to null if they could not be loaded.
typedef PolicyEventPageLoader =
    Future<List<ColonyPolicyEvent>?> Function({
      required int offset,
      required int limit,
      List<PolicyEventType>? types,
    });

/// Every policy change the colony has made, newest first, with filter chips
/// and a button to load older entries.
class PolicyHistoryCard extends StatefulWidget {
  static const int pageSize = 25;

  final PolicyEventPageLoader loadEvents;

  /// Bumped by the section after it saves a change, so the history reloads
  /// and shows it.
  final int revision;

  const PolicyHistoryCard({
    super.key,
    required this.loadEvents,
    required this.revision,
  });

  @override
  State<PolicyHistoryCard> createState() => _PolicyHistoryCardState();
}

class _PolicyHistoryCardState extends State<PolicyHistoryCard> {
  PolicyHistoryFilter _filter = PolicyHistoryFilter.all;
  final List<ColonyPolicyEvent> _events = [];
  bool _isLoading = false;

  /// The next page replaces [_events] rather than adding to them.
  bool _isReloading = false;
  bool _hasMore = true;
  bool _loadFailed = false;

  /// Increases with every reload, so a page that arrives after the filter
  /// changed is dropped.
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant PolicyHistoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) _reload();
  }

  // ── Loading ────────────────────────────────────────────────────────────────

  void _reload() {
    _loadGeneration++;
    setState(() {
      _isReloading = true;
    });
    _loadNextPage();
  }

  Future<void> _loadNextPage() async {
    final generation = _loadGeneration;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });

    final page = await widget.loadEvents(
      offset: _isReloading ? 0 : _events.length,
      limit: PolicyHistoryCard.pageSize,
      types: _filter.eventTypes,
    );
    if (!mounted || generation != _loadGeneration) return;

    setState(() {
      _isLoading = false;
      if (_isReloading) _events.clear();
      _isReloading = false;
      if (page == null) {
        _loadFailed = true;
        return;
      }
      _events.addAll(page);
      _hasMore = page.length == PolicyHistoryCard.pageSize;
    });
  }

  void _selectFilter(PolicyHistoryFilter filter) {
    if (filter == _filter) return;
    _filter = filter;
    _reload();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Policy history',
      icon: Icons.history,
      colorTheme: AppColorThemes.lapis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in PolicyHistoryFilter.values)
                ChoiceChip(
                  label: Text(filter.label),
                  selected: filter == _filter,
                  onSelected: (_) => _selectFilter(filter),
                  selectedColor: AppColors.diamondBlueLight,
                  side: BorderSide(
                    color:
                        filter == _filter
                            ? AppColors.diamondBlueDark
                            : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _buildHistory(),
        ],
      ),
    );
  }

  /// The old entries stay up faded while a reload runs.
  Widget _buildHistory() {
    final isFirstLoad = _isLoading && _events.isEmpty;
    return LoadingTransition(
      stage: isFirstLoad,
      child:
          isFirstLoad
              ? _buildSkeleton(rowCount: 5)
              : ReloadingFade(
                isReloading: _isReloading,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [..._buildEntries(), _buildFooter()],
                ),
              ),
    );
  }

  Widget _buildSkeleton({required int rowCount}) {
    return SkeletonShimmer(
      child: ListSkeleton(rowCount: rowCount, rowHeight: 57, avatarSize: 36),
    );
  }

  List<Widget> _buildEntries() {
    return [
      for (var i = 0; i < _events.length; i++) ...[
        if (i > 0) const Divider(height: 1, color: AppColors.divider),
        PolicyEventTile(event: _events[i]),
      ],
    ];
  }

  Widget _buildFooter() {
    if (_isReloading) return const SizedBox.shrink();
    if (_isLoading) return _buildSkeleton(rowCount: 2);
    if (_loadFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Could not load the policy history.',
                style: TextStyle(fontSize: 14, color: AppColors.errorRedDark),
              ),
            ),
            TextButton(
              onPressed: _loadNextPage,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (_events.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'No policy changes yet.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      );
    }
    if (!_hasMore) return const SizedBox.shrink();
    return Center(
      child: TextButton.icon(
        onPressed: _loadNextPage,
        icon: const Icon(Icons.expand_more),
        label: const Text('Load more'),
      ),
    );
  }
}
