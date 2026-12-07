import 'package:economycraft/classes/mixins/snackbar_service.dart';
import 'package:economycraft/screens/login/widgets/auth_card_shell.dart';
import 'package:economycraft/screens/login/widgets/auth_email_field.dart';
import 'package:economycraft/screens/login/widgets/auth_password_field.dart';
import 'package:economycraft/screens/login/widgets/auth_primary_button.dart';
import 'package:economycraft/screens/login/widgets/remember_password_field.dart';
import 'package:economycraft/services/supabase_helper.dart';
import 'package:economycraft/themes/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SnackbarService {
  // ── State & Controllers ────────────────────────────────────────────────────

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AuthCardShell(
      title: 'Create Your Account',
      subtitle:
          'Sign up with your email and password before linking your Minecraft account.',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthEmailField(controller: _emailController),
            const SizedBox(height: 14),
            AuthPasswordField(
              controller: _passwordController,
              labelText: 'Password',
              prefixIcon: Icons.lock_outline,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validatePassword,
            ),
            const SizedBox(height: 14),
            AuthPasswordField(
              controller: _confirmPasswordController,
              labelText: 'Confirm Password',
              prefixIcon: Icons.lock_reset_outlined,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validateConfirmPassword,
              onSubmitted: (_) => _handleSignup(),
            ),
            const SizedBox(height: 8),
            const RememberPasswordField(),
            const SizedBox(height: 18),
            AuthPrimaryButton(
              label: 'Continue to Account Setup',
              isLoading: _isLoading,
              onPressed: _handleSignup,
            ),
            const SizedBox(height: 12),
            _buildLoginRedirectButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginRedirectButton() {
    return TextButton(
      onPressed: _isLoading ? null : () => context.go('/login'),
      style: TextButton.styleFrom(foregroundColor: AppColors.diamondBlueDark),
      child: const Text('Already have an account? Login'),
    );
  }

  // ── Validation & Actions ───────────────────────────────────────────────────

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Please enter a password';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final confirmPassword = value ?? '';
    if (confirmPassword.isEmpty) {
      return 'Please confirm your password';
    }
    if (confirmPassword != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _handleSignup() async {
    if (_isLoading) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      showErrorSnackbar(context, 'Please fix the highlighted fields');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await SupabaseHelper.player.signUpWithEmail(
        email: email,
        password: password,
      );

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      if (response.user == null) {
        showErrorSnackbar(context, 'Signup failed. Please try again.');
        return;
      }

      if (response.session == null) {
        showInfoSnackbar(
          context,
          'Account created! Please check your email to confirm before logging in.',
          duration: const Duration(seconds: 4),
        );
        context.go('/login');
        return;
      }

      showSuccessSnackbar(context, 'Account created! Complete your setup.');
      context.go('/login/signup/account_setup');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      showErrorSnackbar(context, e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      showErrorSnackbar(context, 'Signup failed. Please try again.');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}
