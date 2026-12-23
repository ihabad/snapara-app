import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 59 — Snapara 2.0 Login and Recovery.
///
/// Back arrow `<-` + existing `SNAPARA` logo/wordmark, `Welcome back` + `Your
/// archive is waiting.`, `Email` & `Password` fields, `Remember me`, `Forgot
/// password` (link-based recovery), lime `Log in`, `or` divider, `Continue
/// with Apple`, `Continue with Google`, and `New to Snapara? Create account`.
class V2LoginRecoveryScreen extends StatefulWidget {
  const V2LoginRecoveryScreen({
    this.controller,
    super.key,
  });

  final AuthenticationController? controller;

  @override
  State<V2LoginRecoveryScreen> createState() => _V2LoginRecoveryScreenState();
}

class _V2LoginRecoveryScreenState extends State<V2LoginRecoveryScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          SnaparaV2Space.gutter,
          SnaparaV2Space.sm,
          SnaparaV2Space.gutter,
          0,
        ),
        child: Row(
          children: [
            SnaparaV2CircleIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.welcome);
                }
              },
            ),
            const Spacer(),
            const SnaparaBrandMark(size: 16),
            const SizedBox(width: 6),
            Text(
              s.appTitle.toUpperCase(),
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 11,
                letterSpacing: 3,
              ),
            ),
            const Spacer(),
            const SizedBox(width: 40),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2LoginWelcomeBack,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          Text(
            s.v2LoginSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          Text(
            s.authEmail,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: s.v2CreateAccountEmailHint,
              hintStyle: const TextStyle(color: SnaparaV2Colors.textMuted),
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.authPassword,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              hintText: '••••••••',
              hintStyle: const TextStyle(color: SnaparaV2Colors.textMuted),
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? s.showcaseShowPassword
                    : s.showcaseHidePassword,
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: SnaparaV2Colors.textMuted,
                  size: 18,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Row(
            children: [
              Checkbox(
                value: _rememberMe,
                onChanged: (v) => setState(() => _rememberMe = v ?? false),
                activeColor: SnaparaV2Colors.lime,
                checkColor: SnaparaV2Colors.onLime,
              ),
              Text(
                s.v2LoginRememberMe,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go(SnaparaV2Routes.resetPassword),
                style: TextButton.styleFrom(
                  foregroundColor: SnaparaV2Colors.limeSoft,
                  textStyle: const TextStyle(fontSize: 12),
                ),
                child: Text(s.v2LoginForgotPassword),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          SnaparaV2PrimaryButton(
            label: s.v2LoginAction,
            onPressed: () {
              final email = _emailController.text.trim();
              final password = _passwordController.text;
              if (widget.controller != null &&
                  email.isNotEmpty &&
                  password.isNotEmpty) {
                widget.controller!.signIn(email, password);
              }
            },
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Text(
            s.authPasswordResetLinkHint,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Row(
            children: [
              const Expanded(
                child: Divider(color: SnaparaV2Colors.hairline, thickness: 1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  s.authOrDivider,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              const Expanded(
                child: Divider(color: SnaparaV2Colors.hairline, thickness: 1),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: widget.controller?.signInWithApple ?? () {},
              style: OutlinedButton.styleFrom(
                backgroundColor: SnaparaV2Colors.surfaceElevated,
                foregroundColor: SnaparaV2Colors.textPrimary,
                side: const BorderSide(color: SnaparaV2Colors.hairline),
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              icon: const Icon(Icons.apple, size: 18),
              label: Text(s.authContinueWithApple),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: widget.controller?.signInWithGoogle ?? () {},
              style: OutlinedButton.styleFrom(
                backgroundColor: SnaparaV2Colors.surfaceElevated,
                foregroundColor: SnaparaV2Colors.textPrimary,
                side: const BorderSide(color: SnaparaV2Colors.hairline),
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              icon: Image.asset(
                'assets/showcase/providers/google-g.png',
                width: 16,
                height: 16,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) =>
                    const Icon(Icons.g_mobiledata_rounded, size: 20),
              ),
              label: Text(s.authContinueWithGoogle),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          TextButton(
            onPressed: () => context.go(SnaparaV2Routes.createAccount),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: SnaparaV2Colors.textMuted,
                  fontSize: 12,
                ),
                children: [
                  TextSpan(text: s.v2LoginNewToSnapara),
                  TextSpan(
                    text: s.v2LoginCreateAccount,
                    style: const TextStyle(
                      color: SnaparaV2Colors.limeSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
