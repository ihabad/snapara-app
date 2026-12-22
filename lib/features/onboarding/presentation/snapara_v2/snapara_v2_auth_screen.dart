import 'package:material_ui/material_ui.dart';

import '../../../authentication/presentation/authentication_controller.dart';
import '../../../premium_showcase/presentation/snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 04: Sign In / Register (Step 3 of 3).
/// Continue with Apple, Continue with Google, Email + Password fields, and
/// "CREATE ACCOUNT" CTA. Wires to [AuthenticationController] when provided;
/// never fakes backend auth if a provider or controller is not configured.
class SnaparaV2AuthScreen extends StatefulWidget {
  const SnaparaV2AuthScreen({
    required this.onContinueToBiometrics,
    required this.onBack,
    this.authController,
    this.initialSignInMode = false,
    super.key,
  });

  final VoidCallback onContinueToBiometrics;
  final VoidCallback onBack;
  final AuthenticationController? authController;
  final bool initialSignInMode;

  @override
  State<SnaparaV2AuthScreen> createState() => _SnaparaV2AuthScreenState();
}

class _SnaparaV2AuthScreenState extends State<SnaparaV2AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late bool _isSignIn = widget.initialSignInMode;
  bool _obscurePassword = true;
  String? _statusMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showProviderNotice(String provider) {
    setState(() {
      _statusMessage =
          '$provider sign-in requires live Firebase OAuth provider configuration on snapara-app-6c224.';
    });
  }

  Future<void> _submitEmailAuth() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final controller = widget.authController;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (controller == null) {
      // Standalone showcase mode: advance to Biometric Lock preview without
      // claiming a real Firebase Auth session was created.
      widget.onContinueToBiometrics();
      return;
    }

    setState(() => _statusMessage = null);
    if (_isSignIn) {
      await controller.signIn(email, password);
    } else {
      await controller.register(email, password);
    }

    if (!mounted) return;
    if (controller.stage == AuthenticationStage.verified ||
        controller.stage == AuthenticationStage.unverified) {
      widget.onContinueToBiometrics();
    } else {
      setState(() {
        _statusMessage =
            'Authentication did not complete. Check your credentials and network connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final working = widget.authController?.working ?? false;

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: SnaparaTokens.textPrimary,
          ),
          onPressed: working ? null : widget.onBack,
        ),
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Step 3 of 3',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textMuted,
              ),
            ),
            Text(
              _isSignIn ? 'Sign In' : 'Create Your Account',
              style: const TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Secure Your Identity',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Link credentials to initialize your local enclave',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                _ProviderButton(
                  icon: Icons.apple,
                  label: 'Continue with Apple',
                  onPressed: working
                      ? null
                      : () => _showProviderNotice('Apple'),
                ),
                const SizedBox(height: 10),
                _ProviderButton(
                  icon: Icons.g_mobiledata_rounded,
                  label: 'Continue with Google',
                  onPressed: working
                      ? null
                      : () => _showProviderNotice('Google'),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Expanded(
                      child: Divider(color: SnaparaTokens.borderHairline),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        'OR USE EMAIL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                          color: SnaparaTokens.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(color: SnaparaTokens.borderHairline),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Email Address',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  style: const TextStyle(color: SnaparaTokens.textPrimary),
                  decoration: _fieldDecoration('name@example.com'),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty || !v.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Secure Password',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autofillHints: _isSignIn
                      ? const [AutofillHints.password]
                      : const [AutofillHints.newPassword],
                  style: const TextStyle(color: SnaparaTokens.textPrimary),
                  decoration: _fieldDecoration('••••••••••••').copyWith(
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: SnaparaTokens.textMuted,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (value) {
                    if ((value ?? '').length < 8) {
                      return 'Use at least 8 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your password derives your local encryption key',
                  style: TextStyle(
                    fontSize: 11,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SnaparaTokens.accentLime.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: SnaparaTokens.accentLime,
                      foregroundColor: SnaparaTokens.bgPure,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: working ? null : _submitEmailAuth,
                    child: Text(
                      _isSignIn ? 'SIGN IN' : 'CREATE ACCOUNT',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: working
                      ? null
                      : () => setState(() => _isSignIn = !_isSignIn),
                  child: Text(
                    _isSignIn
                        ? 'Need an account? Create Account'
                        : 'Already have an account? Sign In',
                    style: const TextStyle(
                      fontSize: 12,
                      color: SnaparaTokens.accentSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: SnaparaTokens.textMuted),
      filled: true,
      fillColor: SnaparaTokens.surfaceCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SnaparaTokens.borderHairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SnaparaTokens.borderHairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: SnaparaTokens.accentLime,
          width: 1.4,
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: SnaparaTokens.surfaceCard,
          foregroundColor: SnaparaTokens.textPrimary,
          side: const BorderSide(color: SnaparaTokens.borderHairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: SnaparaTokens.textPrimary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
