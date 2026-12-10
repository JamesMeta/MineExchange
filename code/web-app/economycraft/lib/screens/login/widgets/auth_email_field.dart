import 'package:economycraft/screens/login/widgets/auth_input_decoration.dart';
import 'package:flutter/material.dart';

/// Shared email form field with standard email validation.
class AuthEmailField extends StatelessWidget {
  final TextEditingController controller;
  final TextInputAction textInputAction;

  const AuthEmailField({
    super.key,
    required this.controller,
    this.textInputAction = TextInputAction.next,
  });

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.email],
      validator: _validateEmail,
      decoration: buildAuthInputDecoration(
        labelText: 'Email',
        prefixIcon: Icons.email_outlined,
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Please enter your email address';
    }
    if (!_emailRegex.hasMatch(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }
}
