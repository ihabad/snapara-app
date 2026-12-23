import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 04 — Snapara 2.0 Age & Account Creation.
///
/// Enforces explicit age confirmation before delegating account creation to
/// [AuthenticationController.register]. Preserves fail-closed verification.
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
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _ageConfirmed = false;
  bool _obscurePassword = true;
  String? _validationError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final displayName = _nameController.text.trim();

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
    await widget.controller.register(
      email,
      password,
      displayName: displayName.isEmpty ? null : displayName,
    );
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
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.sm,
              vertical: SnaparaV2Space.xs,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: SnaparaV2Colors.textPrimary,
                  ),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
                const SizedBox(width: SnaparaV2Space.xs),
                Expanded(
                  child: Text(
                    s.v2CreateAccountTitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.v2CreateAccountSubtitle,
                style: const TextStyle(
                  color: SnaparaV2Colors.textSecondary,
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: SnaparaV2Space.lg),
              SnaparaV2Card(
                color: SnaparaV2Colors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameController,
                      enabled: !working,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: s.v2CreateAccountNameLabel,
                        labelStyle: const TextStyle(
                          color: SnaparaV2Colors.textSecondary,
                        ),
                        filled: true,
                        fillColor: SnaparaV2Colors.surfaceElevated,
                        border: const OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                        ),
                      ),
                    ),
                    const SizedBox(height: SnaparaV2Space.md),
                    TextField(
                      controller: _emailController,
                      enabled: !working,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: s.authEmail,
                        labelStyle: const TextStyle(
                          color: SnaparaV2Colors.textSecondary,
                        ),
                        filled: true,
                        fillColor: SnaparaV2Colors.surfaceElevated,
                        border: const OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                        ),
                      ),
                    ),
                    const SizedBox(height: SnaparaV2Space.md),
                    TextField(
                      controller: _passwordController,
                      enabled: !working,
                      obscureText: _obscurePassword,
                      autofillHints: const [AutofillHints.newPassword],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: s.authPassword,
                        labelStyle: const TextStyle(
                          color: SnaparaV2Colors.textSecondary,
                        ),
                        filled: true,
                        fillColor: SnaparaV2Colors.surfaceElevated,
                        border: const OutlineInputBorder(
                          borderRadius: SnaparaV2Radius.control,
                        ),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? s.showcaseShowPassword
                              : s.showcaseHidePassword,
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: SnaparaV2Colors.textSecondary,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SnaparaV2Space.md),
                    CheckboxListTile(
                      value: _ageConfirmed,
                      onChanged: working
                          ? null
                          : (value) => setState(() {
                              _ageConfirmed = value ?? false;
                              if (_ageConfirmed) _validationError = null;
                            }),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      activeColor: SnaparaV2Colors.lime,
                      checkColor: SnaparaV2Colors.onLime,
                      title: Text(
                        s.v2CreateAccountAgeCheck,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: SnaparaV2Space.sm),
                      Text(
                        errorText,
                        style: const TextStyle(
                          color: SnaparaV2Colors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: SnaparaV2Space.md),
              Text(
                s.authPasswordResetLinkHint,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: SnaparaV2Colors.textMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
          bottomBar: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaV2PrimaryButton(
                label: s.v2CreateAccountSubmit,
                loading: working,
                onPressed: _submit,
              ),
              const SizedBox(height: SnaparaV2Space.sm),
              TextButton(
                onPressed: working ? null : () => context.go('/sign-in'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    SnaparaV2Space.minTarget,
                    SnaparaV2Space.minTarget,
                  ),
                  foregroundColor: SnaparaV2Colors.textSecondary,
                ),
                child: Text(s.authBackToLogIn),
              ),
            ],
          ),
        );
      },
    );
  }
}
