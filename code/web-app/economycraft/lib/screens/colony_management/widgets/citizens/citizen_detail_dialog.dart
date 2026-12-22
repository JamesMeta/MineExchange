import 'package:economycraft/classes/modals/colony_citizen.dart';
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

  const CitizenDetailDialog({
    super.key,
    required this.citizen,
    required this.isOwner,
    required this.loadReputationEvents,
    this.jobName,
  });

  static const double _maxWidth = 420;
  static const double _maxHeight = 640;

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
