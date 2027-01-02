import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/common_widgets/dashboard_card.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/add_citizen_dialog.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// How many AI citizens the colony has and the button that adds one.
class ColonyPopulationCard extends StatefulWidget {
  final int population;
  final Future<List<AiType>> Function() loadJobs;
  final Future<bool?> Function(String name) isNameAvailable;
  final Future<Player?> Function(AiType job, String? name) onAddCitizen;

  const ColonyPopulationCard({
    super.key,
    required this.population,
    required this.loadJobs,
    required this.isNameAvailable,
    required this.onAddCitizen,
  });

  @override
  State<ColonyPopulationCard> createState() => _ColonyPopulationCardState();
}

class _ColonyPopulationCardState extends State<ColonyPopulationCard>
    with SnackbarService {
  Future<void> _openAddCitizenDialog() async {
    final citizen = await showDialog<Player>(
      context: context,
      builder:
          (_) => AddCitizenDialog(
            loadJobs: widget.loadJobs,
            isNameAvailable: widget.isNameAvailable,
            onAddCitizen: widget.onAddCitizen,
          ),
    );
    if (!mounted || citizen == null) return;

    showSuccessSnackbar(context, '${citizen.name} joined your colony!');
  }

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      title: 'Population',
      icon: Icons.groups_outlined,
      colorTheme: AppColorThemes.lapis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI citizens',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      widget.population.toString(),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.lapisBlue,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _openAddCitizenDialog,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
                label: const Text('Add AI citizen'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.lapisBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildHonourSystemNote(),
        ],
      ),
    );
  }

  Widget _buildHonourSystemNote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningAmberLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.warningAmberDark),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Only add an AI citizen when one joins your colony in-game, with '
              'the same job. Colonies are audited, and a mismatch costs a '
              'large amount of reputation.',
              style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
