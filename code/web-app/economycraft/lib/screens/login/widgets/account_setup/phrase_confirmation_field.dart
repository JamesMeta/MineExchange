import 'package:economycraft/screens/login/widgets/auth_input_decoration.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// Text field that requires the user to type [requiredPhrase] exactly.
///
/// Comparison ignores letter case and extra whitespace. Reports changes to the
/// match state through [onMatchChanged] so the parent can gate progression.
class PhraseConfirmationField extends StatefulWidget {
  final String requiredPhrase;
  final ValueChanged<bool> onMatchChanged;
  final ValueChanged<String>? onSubmitted;

  const PhraseConfirmationField({
    super.key,
    required this.requiredPhrase,
    required this.onMatchChanged,
    this.onSubmitted,
  });

  @override
  State<PhraseConfirmationField> createState() =>
      _PhraseConfirmationFieldState();
}

class _PhraseConfirmationFieldState extends State<PhraseConfirmationField> {
  final TextEditingController _controller = TextEditingController();
  bool _isMatch = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            children: [
              const TextSpan(text: 'Type '),
              TextSpan(
                text: '"${widget.requiredPhrase}"',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: ' to continue.'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          onChanged: _handleChanged,
          onSubmitted: widget.onSubmitted,
          minLines: 1,
          maxLines: 3,
          decoration: buildAuthInputDecoration(
            labelText: 'Type the phrase here',
            prefixIcon: Icons.edit_note_rounded,
            suffixIcon:
                _isMatch
                    ? const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.emeraldGreenDark,
                    )
                    : null,
          ),
        ),
      ],
    );
  }

  void _handleChanged(String value) {
    final isMatch = _normalize(value) == _normalize(widget.requiredPhrase);
    if (isMatch == _isMatch) return;

    setState(() {
      _isMatch = isMatch;
    });
    widget.onMatchChanged(isMatch);
  }

  String _normalize(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
