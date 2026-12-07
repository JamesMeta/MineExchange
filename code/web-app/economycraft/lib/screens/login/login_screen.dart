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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SnackbarService {
  // ── State & Controllers ────────────────────────────────────────────────────

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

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
      title: 'Welcome Back',
      subtitle: 'Log in with your email and password to access your account.',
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
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: _validatePassword,
              onSubmitted: (_) => _handleLogin(),
            ),
            const SizedBox(height: 8),
            _buildOptionsRow(),
            const SizedBox(height: 18),
            AuthPrimaryButton(
              label: 'Login',
              isLoading: _isLoading,
              onPressed: _handleLogin,
            ),
            const SizedBox(height: 12),
            _buildSignupRedirectButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsRow() {
    return Row(
      children: [
        const Expanded(child: RememberPasswordField()),
        TextButton(
          onPressed: _isLoading ? null : _handleForgotPassword,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.diamondBlueDark,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text('Forgot Password?'),
        ),
      ],
    );
  }

  Widget _buildSignupRedirectButton() {
    return TextButton(
      onPressed: _isLoading ? null : () => context.go('/login/signup'),
      style: TextButton.styleFrom(foregroundColor: AppColors.diamondBlueDark),
      child: const Text("Don't have an account? Sign Up"),
    );
  }

  // ── Validation & Actions ───────────────────────────────────────────────────

  String? _validatePassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  void _handleForgotPassword() {
    showInfoSnackbar(
      context,
      'Password reset is not available yet. Please contact an admin.',
    );
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      showErrorSnackbar(context, 'Please enter your email and password');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await SupabaseHelper.player.signInWithEmail(
        email: email,
        password: password,
      );

      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      if (response.user != null) {
        context.go('/home');
      } else {
        showErrorSnackbar(
          context,
          'Login failed. Please check your credentials.',
        );
      }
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
      showErrorSnackbar(context, 'An error occurred. Please try again.');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
