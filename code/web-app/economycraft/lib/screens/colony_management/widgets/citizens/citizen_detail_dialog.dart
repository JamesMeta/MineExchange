import 'package:economycraft/classes/modals/colony_citizen.dart';
import 'package:economycraft/classes/modals/loan.dart';
import 'package:economycraft/classes/modals/reputation_event.dart';
import 'package:economycraft/screens/colony_management/widgets/citizens/citizen_detail_panel.dart';
import 'package:flutter/material.dart';

/// [CitizenDetailPanel] in a dialog, for screens too narrow for a side panel.
class CitizenDetailDialog extends StatelessWidget {
  final ColonyCitizen citizen;
  final bool isOwner;
  final String? jobName;
  final Future<List<ReputationEvent>?> Function(int userId)
  loadReputationEvents;
  final Future<bool> Function(ColonyCitizen citizen, Loan loan) onBailOut;

  const CitizenDetailDialog({
    super.key,
    required this.citizen,
    required this.isOwner,
    required this.loadReputationEvents,
    required this.onBailOut,
    this.jobName,
  });

  static const double _maxWidth = 420;
  static const double _maxHeight = 640;

  /// This dialog shows the citizen as they were when it opened, so close it
  /// after a bailout; the section reloads the citizens behind it.
  Future<bool> _bailOutAndClose(
    BuildContext context,
    ColonyCitizen citizen,
    Loan loan,
  ) async {
    final bailedOut = await onBailOut(citizen, loan);
    if (bailedOut && context.mounted) Navigator.of(context).pop();
    return bailedOut;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: _maxWidth,
          maxHeight: _maxHeight,
        ),
        child: Stack(
          children: [
            CitizenDetailPanel(
              citizen: citizen,
              isOwner: isOwner,
              jobName: jobName,
              loadReputationEvents: loadReputationEvents,
              onBailOut:
                  (citizen, loan) => _bailOutAndClose(context, citizen, loan),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close',
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
