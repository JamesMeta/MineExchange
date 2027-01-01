import 'package:economycraft/classes/colony_rename_result.dart';
import 'package:economycraft/classes/picture_upload_result.dart';
import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/company.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_details_card.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_identity_card.dart';
import 'package:economycraft/screens/colony_management/widgets/settings/colony_population_card.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:flutter/material.dart';

/// Settings section: the colony's name and avatar, its population and its
/// read-only details. Holds the backend calls; the cards own their UI state.
class ColonySettingsSection extends StatelessWidget {
  final Company colony;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onAvatarChanged;
  final ValueChanged<int> onPopulationChanged;

  /// Called once a new citizen exists, even if the recount failed.
  final VoidCallback onCitizenAdded;

  const ColonySettingsSection({
    super.key,
    required this.colony,
    required this.onNameChanged,
    required this.onAvatarChanged,
    required this.onPopulationChanged,
    required this.onCitizenAdded,
  });

  static const double _wideLayoutBreakpoint = 800;

  @override
  Widget build(BuildContext context) {
    final identityCard = ColonyIdentityCard(
      colony: colony,
      onRename: _renameColony,
      onChangeAvatar: _changeAvatar,
    );
    final populationCard = ColonyPopulationCard(
      population: colony.population,
      loadJobs: _loadJobs,
      isNameAvailable: _isCitizenNameAvailable,
      onAddCitizen: _addCitizen,
    );
    final detailsCard = ColonyDetailsCard(colony: colony);

    return SingleChildScrollView(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < _wideLayoutBreakpoint) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identityCard,
                const SizedBox(height: 20),
                populationCard,
                const SizedBox(height: 20),
                detailsCard,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: identityCard),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    populationCard,
                    const SizedBox(height: 20),
                    detailsCard,
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────

  /// Saves the new name if no other colony has it.
  Future<ColonyRenameResult> _renameColony(String newName) async {
    final isAvailable = await SupabaseHelper.company.checkForCompanyName(
      newName,
    );
    if (isAvailable == null) return ColonyRenameResult.failed;
    if (!isAvailable) return ColonyRenameResult.nameTaken;

    final saved = await SupabaseHelper.company.updateCompanyName(
      colony.id,
      newName,
    );
    if (!saved) return ColonyRenameResult.failed;

    onNameChanged(newName);
    return ColonyRenameResult.renamed;
  }

  Future<PictureUploadResult> _changeAvatar() async {
    final upload = await SupabaseHelper.storage.updateCompanyAvatar(colony.id);
    final newAvatarUrl = upload.url;
    if (newAvatarUrl != null) onAvatarChanged(newAvatarUrl);
    return upload;
  }

  Future<List<AiType>> _loadJobs() {
    return SupabaseHelper.company.getAiTypes();
  }

  Future<bool?> _isCitizenNameAvailable(String name) {
    return SupabaseHelper.company.isCitizenNameAvailable(name);
  }

  /// Creates the AI citizen, then recounts the colony's population. If the
  /// recount fails the citizen still exists; the next recount corrects it.
  Future<Player?> _addCitizen(AiType job, String? name) async {
    final citizen = await SupabaseHelper.company.addAiCitizen(
      colonyId: colony.id,
      job: job,
      name: name,
    );
    if (citizen == null) return null;

    final population = await SupabaseHelper.company.updateColonyPopulation(
      colony.id,
    );
    if (population != null) onPopulationChanged(population);
    onCitizenAdded();
    return citizen;
  }
}
