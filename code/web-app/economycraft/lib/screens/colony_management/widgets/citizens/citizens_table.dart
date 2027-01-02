import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_role_badge.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Sortable table of citizens. Owns its sort order; selection is passed in.
class CitizensTable extends StatefulWidget {
  final List<ColonyCitizen> citizens;
  final int ownerPlayerId;

  /// `ai_type` row id → job name, for labelling AI citizens.
  final Map<int, String> jobNames;

  /// Highlighted row, or null to highlight none.
  final int? selectedPlayerId;
  final ValueChanged<ColonyCitizen> onCitizenSelected;

  const CitizensTable({
    super.key,
    required this.citizens,
    required this.ownerPlayerId,
    required this.jobNames,
    required this.selectedPlayerId,
    required this.onCitizenSelected,
  });

  @override
  State<CitizensTable> createState() => _CitizensTableState();
}

/// The table's columns, in display order.
enum _CitizenColumn {
  name('Citizen', isNumeric: false),
  balance('Balance', isNumeric: true),
  debt('Debt', isNumeric: true),
  nextPayment('Next payment', isNumeric: false),
  missed('Missed', isNumeric: true),
  listings('Listings', isNumeric: true);

  final String label;
  final bool isNumeric;

  const _CitizenColumn(this.label, {required this.isNumeric});
}

class _CitizensTableState extends State<CitizensTable> {
  static final _currencyFormat = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 0,
  );
  static final _dateFormat = DateFormat('MMM d');

  _CitizenColumn _sortColumn = _CitizenColumn.balance;
  bool _sortAscending = false;

  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();

  void _sortBy(_CitizenColumn column, bool ascending) {
    setState(() {
      _sortColumn = column;
      _sortAscending = ascending;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowMedium,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child:
            widget.citizens.isEmpty ? _buildEmpty() : _buildScrollableTable(),
      ),
    );
  }

  // ── Scrolling ──────────────────────────────────────────────────────────────

  /// Scrolls both ways, with both scrollbars always visible and pinned to
  /// the edges of the visible area rather than the edges of the table.
  ///
  /// The vertical scroll view sits inside the horizontal one, so its scroll
  /// notifications arrive one level deep; the outer scrollbar listens for
  /// those (depth 1) so it tracks vertical scrolling.
  Widget _buildScrollableTable() {
    return LayoutBuilder(
      builder:
          (context, constraints) => Scrollbar(
            controller: _verticalController,
            thumbVisibility: true,
            notificationPredicate: (notification) => notification.depth == 1,
            child: Scrollbar(
              controller: _horizontalController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _horizontalController,
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  controller: _verticalController,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: _buildTable(),
                  ),
                ),
              ),
            ),
          ),
    );
  }

  // ── Table ──────────────────────────────────────────────────────────────────

  Widget _buildTable() {
    return DataTable(
      showCheckboxColumn: false,
      sortColumnIndex: _sortColumn.index,
      sortAscending: _sortAscending,
      headingRowColor: const WidgetStatePropertyAll(AppColors.headerBackground),
      columns: [
        for (final column in _CitizenColumn.values)
          DataColumn(
            label: Text(
              column.label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            numeric: column.isNumeric,
            onSort: (_, ascending) => _sortBy(column, ascending),
          ),
      ],
      rows: [for (final citizen in _sortedCitizens()) _buildRow(citizen)],
    );
  }

  DataRow _buildRow(ColonyCitizen citizen) {
    final player = citizen.player;
    final nextPayment = citizen.nextPaymentDue;

    return DataRow(
      selected: player.id == widget.selectedPlayerId,
      color: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected)
                ? AppColors.diamondBlueLight
                : null,
      ),
      onSelectChanged: (_) => widget.onCitizenSelected(citizen),
      cells: [
        DataCell(_buildNameCell(citizen)),
        DataCell(
          Text(
            _currencyFormat.format(player.money),
            style: TextStyle(
              color:
                  player.money < 0
                      ? AppColors.errorRedDark
                      : AppColors.textPrimary,
            ),
          ),
        ),
        DataCell(
          Text(
            citizen.totalDebt > 0
                ? _currencyFormat.format(citizen.totalDebt)
                : '—',
          ),
        ),
        DataCell(
          Text(
            nextPayment == null ? '—' : _dateFormat.format(nextPayment),
            style: TextStyle(
              color:
                  _isOverdue(nextPayment)
                      ? AppColors.errorRedDark
                      : AppColors.textPrimary,
            ),
          ),
        ),
        DataCell(_buildMissedCell(citizen.missedPayments)),
        DataCell(Text(citizen.activeListings.length.toString())),
      ],
    );
  }

  Widget _buildNameCell(ColonyCitizen citizen) {
    final player = citizen.player;
    final aiTypeId = player.aiTypeId;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(player.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        CitizenRoleBadge(
          isOwner: player.id == widget.ownerPlayerId,
          isAi: player.ai,
          jobName: aiTypeId == null ? null : widget.jobNames[aiTypeId],
        ),
      ],
    );
  }

  Widget _buildMissedCell(int missedPayments) {
    if (missedPayments == 0) return const Text('0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.errorRedLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        missedPayments.toString(),
        style: const TextStyle(
          color: AppColors.errorRedDark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(30),
        child: Text(
          'No citizens match these filters.',
          style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  // ── Sorting ────────────────────────────────────────────────────────────────

  List<ColonyCitizen> _sortedCitizens() {
    return [...widget.citizens]..sort(_compare);
  }

  /// Compares in the chosen direction. Citizens with no payment due come last
  /// in both directions.
  int _compare(ColonyCitizen a, ColonyCitizen b) {
    if (_sortColumn == _CitizenColumn.nextPayment) {
      final aHasPayment = a.nextPaymentDue != null;
      final bHasPayment = b.nextPaymentDue != null;
      if (aHasPayment != bHasPayment) return aHasPayment ? -1 : 1;
    }
    return _sortAscending ? _compareValues(a, b) : _compareValues(b, a);
  }

  int _compareValues(ColonyCitizen a, ColonyCitizen b) {
    return switch (_sortColumn) {
      _CitizenColumn.name => a.player.name.toLowerCase().compareTo(
        b.player.name.toLowerCase(),
      ),
      _CitizenColumn.balance => a.player.money.compareTo(b.player.money),
      _CitizenColumn.debt => a.totalDebt.compareTo(b.totalDebt),
      _CitizenColumn.nextPayment => _compareDates(
        a.nextPaymentDue,
        b.nextPaymentDue,
      ),
      _CitizenColumn.missed => a.missedPayments.compareTo(b.missedPayments),
      _CitizenColumn.listings => a.activeListings.length.compareTo(
        b.activeListings.length,
      ),
    };
  }

  int _compareDates(DateTime? a, DateTime? b) {
    if (a == null || b == null) return 0;
    return a.compareTo(b);
  }

  bool _isOverdue(DateTime? dueDate) {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate.isBefore(DateTime(now.year, now.month, now.day));
  }

  @override
  void dispose() {
    _verticalController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }
}
