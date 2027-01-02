import 'package:economycraft/classes/modals/ai_type.dart';
import 'package:economycraft/classes/modals/player.dart';
import 'package:economycraft/common_widgets/form_skeleton.dart';
import 'package:economycraft/common_widgets/future_content.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Picks a job and an optional name for a new AI citizen, then creates it.
///
/// Pops the created [Player], or nothing if cancelled.
class AddCitizenDialog extends StatefulWidget {
  final Future<List<AiType>> Function() loadJobs;

  /// Resolves to null if the name could not be checked.
  final Future<bool?> Function(String name) isNameAvailable;
  final Future<Player?> Function(AiType job, String? name) onAddCitizen;

  const AddCitizenDialog({
    super.key,
    required this.loadJobs,
    required this.isNameAvailable,
    required this.onAddCitizen,
  });

  @override
  State<AddCitizenDialog> createState() => _AddCitizenDialogState();
}

class _AddCitizenDialogState extends State<AddCitizenDialog> {
  static const int _maxNameLength = 32;

  late final Future<List<AiType>> _jobsFuture;
  final TextEditingController _nameController = TextEditingController();

  AiType? _selectedJob;
  String? _nameError;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _jobsFuture = widget.loadJobs();
  }

  /// Custom names must contain a space. Real Minecraft usernames can't, so a
  /// citizen can never take a username a real player needs at signup.
  String? _validateName(String name) {
    if (name.isEmpty) return null;
    if (name.length > _maxNameLength) {
      return 'Names can be at most $_maxNameLength characters.';
    }
    if (!name.contains(' ')) {
      return 'Give a first and last name, e.g. "Steve Miner".';
    }
    return null;
  }

  Future<void> _submit() async {
    final job = _selectedJob;
    if (job == null) return;

    final name = _nameController.text.trim();
    final nameError = _validateName(name);
    setState(() {
      _nameError = nameError;
      _submitError = null;
    });
    if (nameError != null) return;

    setState(() => _isSubmitting = true);

    if (name.isNotEmpty) {
      final isAvailable = await widget.isNameAvailable(name);
      if (!mounted) return;
      if (isAvailable != true) {
        setState(() {
          _isSubmitting = false;
          _nameError =
              isAvailable == null
                  ? 'Could not check that name. Please try again.'
                  : 'That name is already taken.';
        });
        return;
      }
    }

    final citizen = await widget.onAddCitizen(job, name.isEmpty ? null : name);
    if (!mounted) return;

    if (citizen != null) {
      Navigator.of(context).pop(citizen);
      return;
    }
    setState(() {
      _isSubmitting = false;
      _submitError = 'Could not add the citizen. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Stay open until the request finishes, so its result is shown.
      canPop: !_isSubmitting,
      child: AlertDialog(
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          'Add AI citizen',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 420,
          child: FutureContent<List<AiType>>(
            future: _jobsFuture,
            skeleton: const FormSkeleton(blockHeights: [22, 56, 78]),
            error: _buildNoJobs(),
            builder:
                (context, jobs) =>
                    jobs.isEmpty ? _buildNoJobs() : _buildForm(jobs),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _selectedJob == null || _isSubmitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.lapisBlue,
              foregroundColor: Colors.white,
            ),
            child:
                _isSubmitting
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : const Text('Add AI citizen'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoJobs() {
    return const Text(
      'No jobs are available right now. Please try again later.',
      style: TextStyle(color: AppColors.textSecondary),
    );
  }

  Widget _buildForm(List<AiType> jobs) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose the job this citizen has in your MineColonies colony.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        DropdownMenu<AiType>(
          expandedInsets: EdgeInsets.zero,
          label: const Text('Job'),
          enabled: !_isSubmitting,
          menuHeight: 300,
          onSelected: (job) => setState(() => _selectedJob = job),
          dropdownMenuEntries: [
            for (final job in jobs)
              DropdownMenuEntry<AiType>(value: job, label: job.name),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameController,
          enabled: !_isSubmitting,
          maxLength: _maxNameLength,
          decoration: InputDecoration(
            labelText: 'Name (optional)',
            hintText: 'Leave blank for a default name',
            errorText: _nameError,
            border: const OutlineInputBorder(),
          ),
        ),
        if (_submitError != null)
          Text(
            _submitError!,
            style: const TextStyle(color: AppColors.errorRedDark),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
