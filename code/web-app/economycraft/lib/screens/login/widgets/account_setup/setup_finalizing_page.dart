import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Page 6: loading screen that runs the final setup tasks.
///
/// [runSetupTasks] returns true on success, after which [onComplete] is called.
/// On failure the user can retry; the parent skips tasks that already finished.
class SetupFinalizingPage extends StatefulWidget {
  final Future<bool> Function() runSetupTasks;
  final VoidCallback onComplete;

  const SetupFinalizingPage({
    super.key,
    required this.runSetupTasks,
    required this.onComplete,
  });

  @override
  State<SetupFinalizingPage> createState() => _SetupFinalizingPageState();
}

class _SetupFinalizingPageState extends State<SetupFinalizingPage> {
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _runTasks();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: _hasFailed ? _buildFailure() : _buildLoading(),
      ),
    );
  }

  Widget _buildLoading() {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: CircularProgressIndicator(
            strokeWidth: 4,
            color: AppColors.emeraldGreenDark,
          ),
        ),
        SizedBox(height: 20),
        Text(
          'Setting up your colony...',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Creating your loan and delivering your starting items. '
          'Please don\'t close this page.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFailure() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 48,
          color: AppColors.errorRedDark,
        ),
        const SizedBox(height: 16),
        const Text(
          'Something went wrong while finishing your setup.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Please try again. If this keeps happening, contact support.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          label: 'Try Again',
          isLoading: false,
          onPressed: _retry,
        ),
      ],
    );
  }

  Future<void> _runTasks() async {
    final isSuccess = await widget.runSetupTasks();

    if (!mounted) return;
    if (isSuccess) {
      widget.onComplete();
      return;
    }
    setState(() {
      _hasFailed = true;
    });
  }

  void _retry() {
    setState(() {
      _hasFailed = false;
    });
    _runTasks();
  }
}
