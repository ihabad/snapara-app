import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 04 — Snapara 2.0 Age & Account Creation.
///
/// Enforces explicit 18+ age confirmation (fail-closed) before delegating
/// account creation to [AuthenticationController.register].
class V2AgeAccountCreationScreen extends StatefulWidget {
  const V2AgeAccountCreationScreen({
    required this.controller,
    super.key,
  });

  final AuthenticationController controller;

  @override
  State<V2AgeAccountCreationScreen> createState() =>
      _V2AgeAccountCreationScreenState();
}

class _V2AgeAccountCreationScreenState
    extends State<V2AgeAccountCreationScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _ageConfirmed = false;
  bool _obscurePassword = true;
  String? _validationError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!_ageConfirmed) {
      setState(() => _validationError = s.v2CreateAccountAgeRequired);
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _validationError = s.authEmailRequired);
      return;
    }
    if (password.length < 8) {
      setState(() => _validationError = s.authWeakPassword);
      return;
    }

    setState(() => _validationError = null);
    await widget.controller.register(email, password);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final working = widget.controller.working;
        final errorText = _validationError;
        return SnaparaV2EntryScaffold(
          backgroundColor: SnaparaV2Colors.canvas,
          topBar: Padding(
            padding: const EdgeInsets.fromLTRB(
              SnaparaV2Space.gutter,
              SnaparaV2Space.sm,
              SnaparaV2Space.gutter,
              SnaparaV2Space.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SnaparaV2CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: working
                          ? null
                          : () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(SnaparaV2Routes.welcome);
                              }
                            },
                    ),
                    const Spacer(),
                    Text(
                      s.v2CreateAccountStepLabel,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.md),
                ClipRRect(
                  borderRadius: SnaparaV2Radius.pill,
                  child: const LinearProgressIndicator(
                    value: 0.25,
                    minHeight: 4,
                    backgroundColor: SnaparaV2Colors.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      SnaparaV2Colors.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaV2Space.xs),
              Text(
                s.v2CreateAccountTitle,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 28,
                  height: 1.12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: SnaparaV2Space.sm),
              Text(
                s.v2CreateAccountSubtitle,
                style: const TextStyle(
                  color: SnaparaV2Colors.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: SnaparaV2Space.lg),
              Material(
                color: SnaparaV2Colors.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                  side: BorderSide(color: SnaparaV2Colors.hairline),
                ),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  value: _ageConfirmed,
                  onChanged: working
                      ? null
                      : (value) => setState(() {
                          _ageConfirmed = value ?? false;
                          if (_ageConfirmed) _validationError = null;
                        }),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: SnaparaV2Space.sm,
                    vertical: 2,
                  ),
                  activeColor: SnaparaV2Colors.lime,
                  checkColor: SnaparaV2Colors.onLime,
                  side: const BorderSide(color: SnaparaV2Colors.textMuted),
                  title: Text(
                    s.v2CreateAccountAgeCheck,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SnaparaV2Space.lg),
              Text(
                s.authEmail,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: SnaparaV2Space.xs + 2),
              TextField(
                controller: _emailController,
                enabled: !working,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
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
                    horizontal: SnaparaV2Space.md + 2,
                    vertical: SnaparaV2Space.md,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: SnaparaV2Radius.control,
                    borderSide: BorderSide(color: SnaparaV2Colors.hairline),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: SnaparaV2Radius.control,
                    borderSide: BorderSide(color: SnaparaV2Colors.lime),
                  ),
                ),
              ),
              const SizedBox(height: SnaparaV2Space.md),
              Text(
                s.authPassword,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: SnaparaV2Space.xs + 2),
              TextField(
                controller: _passwordController,
                enabled: !working,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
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
                    horizontal: SnaparaV2Space.md + 2,
                    vertical: SnaparaV2Space.md,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: SnaparaV2Radius.control,
                    borderSide: BorderSide(color: SnaparaV2Colors.hairline),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: SnaparaV2Radius.control,
                    borderSide: BorderSide(color: SnaparaV2Colors.lime),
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
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              if (errorText != null) ...[
                const SizedBox(height: SnaparaV2Space.sm),
                Text(
                  errorText,
                  style: const TextStyle(
                    color: SnaparaV2Colors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: SnaparaV2Space.lg),
              SnaparaV2PrimaryButton(
                label: s.v2CreateAccountSubmit,
                loading: working,
                onPressed: _submit,
              ),
              const SizedBox(height: SnaparaV2Space.md),
              Row(
                children: [
                  const Expanded(
                    child: Divider(
                      color: SnaparaV2Colors.hairline,
                      thickness: 1,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaV2Space.md,
                    ),
                    child: Text(
                      s.authOrDivider,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(
                      color: SnaparaV2Colors.hairline,
                      thickness: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaV2Space.md),
              _ProviderAuthButton(
                label: s.authContinueWithApple,
                icon: const Icon(
                  Icons.apple,
                  size: 19,
                  color: SnaparaV2Colors.textPrimary,
                ),
                onPressed: working ? null : widget.controller.signInWithApple,
              ),
              const SizedBox(height: SnaparaV2Space.sm),
              _ProviderAuthButton(
                label: s.authContinueWithGoogle,
                icon: Image.asset(
                  'assets/showcase/providers/google-g.png',
                  width: 17,
                  height: 17,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) => const Icon(
                    Icons.g_mobiledata_rounded,
                    size: 20,
                    color: SnaparaV2Colors.textPrimary,
                  ),
                ),
                onPressed: working ? null : widget.controller.signInWithGoogle,
              ),
              const SizedBox(height: SnaparaV2Space.lg),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                  children: [
                    TextSpan(text: s.v2CreateAccountLegalPrefix),
                    TextSpan(
                      text: s.showcaseTerms,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    TextSpan(text: s.v2CreateAccountLegalAnd),
                    TextSpan(
                      text: s.authPrivacyPolicy,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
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
            ],
          ),
        );
      },
    );
  }
}

class _ProviderAuthButton extends StatelessWidget {
  const _ProviderAuthButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: SnaparaV2Colors.surfaceElevated,
          foregroundColor: SnaparaV2Colors.textPrimary,
          side: const BorderSide(color: SnaparaV2Colors.hairline),
          shape: const RoundedRectangleBorder(
            borderRadius: SnaparaV2Radius.control,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 10),
            Flexible(
              child: Text(label, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
