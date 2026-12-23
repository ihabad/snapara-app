import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_otp_field.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/account_boundary.dart';
import 'auth_shared.dart';
import 'authentication_controller.dart';

/// Screen 07 — Forgot Password.
/// Official logo, Email input, Send Code CTA advancing to Screen 08
/// (Password Reset Verification), and Back to Log In link.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.controller.recoveryEmail ?? '',
  );

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final sent = await widget.controller.resetPassword(_email.text.trim());
    if (sent && mounted) {
      context.push('/reset-password-verify');
    }
  }

  void _backToLogIn() {
    widget.controller.clearRecoveryFlow();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/sign-in');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.controller;

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final working = auth.working;
        final notice = mapAuthNoticeText(s, auth);
        final isError = auth.notice == AuthenticationNotice.failed;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: SnaparaIconButton(
                    label: s.showcaseBack,
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: working ? null : _backToLogIn,
                  ),
                  title: s.authForgotPasswordTitle,
                  centerTitle: true,
                  trailing: const SizedBox(width: SnaparaSpace.minTarget),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: SnaparaSpace.md),
                const Center(
                  child: SnaparaBrandMark(size: 52, framedOnDark: true),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaHeading(
                  s.authForgotPasswordTitle,
                  page: true,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Text(
                  s.authForgotPasswordSubtitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText,
                ),
                const SizedBox(height: SnaparaSpace.xl),
                AuthCardSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SnaparaField(
                        label: s.authEmail,
                        externalLabel: true,
                        hintText: s.authEmailPlaceholder,
                        fillColor: context.palette.surfaceContainerLowest,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        action: TextInputAction.done,
                        validator: (input) =>
                            AuthValidators.validateEmail(input, s),
                        onSubmitted: (_) => _submit(),
                      ),
                      if (working) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        LinearProgressIndicator(semanticsLabel: s.authChecking),
                      ],
                      if (notice != null && isError) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        AuthInlineBanner(message: notice, isError: true),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaAction(
                        label: s.authSendCodeAction,
                        onPressed: working ? null : _submit,
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(
                        s.authPasswordResetLinkHint,
                        textAlign: TextAlign.center,
                        style: context.metadata,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Center(
                  child: AuthLinkButton(
                    label: s.authBackToLogIn,
                    onTap: working ? null : _backToLogIn,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Screen 08 — Password Reset Verification.
/// OTP recovery code verification with autofill, resend cooldown, and explicit
/// loading/expired/invalid states advancing to Screen 09 (Reset Password).
class PasswordResetVerifyPage extends StatefulWidget {
  const PasswordResetVerifyPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<PasswordResetVerifyPage> createState() =>
      _PasswordResetVerifyPageState();
}

class _PasswordResetVerifyPageState extends State<PasswordResetVerifyPage> {
  final _codeController = TextEditingController();
  String? _localCodeError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final s = AppLocalizations.of(context);
    final code = _codeController.text.trim();
    if (code.length < 6) {
      setState(() => _localCodeError = s.authCodeRequired);
      return;
    }
    setState(() => _localCodeError = null);
    FocusScope.of(context).unfocus();
    final ok = await widget.controller.verifyPasswordResetCode(code);
    if (ok && mounted) {
      context.push('/reset-password-new');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.controller;

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final working = auth.working;
        final remoteNotice = mapAuthNoticeText(s, auth);
        final isRemoteError = auth.notice == AuthenticationNotice.failed;
        final hasCodeError =
            _localCodeError != null ||
            (isRemoteError &&
                (auth.failureReason == AuthFailureReason.invalidCode ||
                    auth.failureReason == AuthFailureReason.codeExpired));
        final displayMessage = _localCodeError ?? remoteNotice;
        final displayIsError = _localCodeError != null || isRemoteError;
        final email = auth.recoveryEmail;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: SnaparaIconButton(
                    label: s.showcaseBack,
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: working
                        ? null
                        : () {
                            auth.clearNotice();
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/forgot-password');
                            }
                          },
                  ),
                  title: s.authResetVerifyTitle,
                  centerTitle: true,
                  trailing: const SizedBox(width: SnaparaSpace.minTarget),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.md),
              const Center(
                child: SnaparaBrandMark(size: 52, framedOnDark: true),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaHeading(
                s.authResetVerifyTitle,
                page: true,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: SnaparaSpace.sm),
              Text(
                s.authResetVerifySubtitle,
                textAlign: TextAlign.center,
                style: context.secondaryText,
              ),
              if (email != null && email.isNotEmpty) ...[
                const SizedBox(height: SnaparaSpace.xs),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: context.readingText.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: SnaparaSpace.md),
              AuthInlineBanner(
                message: s.authPasswordResetVerifyLinkBanner,
              ),
              const SizedBox(height: SnaparaSpace.xs),
              Center(
                child: AuthLinkButton(
                  label: s.authBackToLogIn,
                  onTap: working
                      ? null
                      : () {
                          auth.clearRecoveryFlow();
                          context.go('/sign-in');
                        },
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              AuthCardSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SnaparaOtpField(
                      controller: _codeController,
                      label: s.authOtpLabel,
                      enabled: !working,
                      hasError: hasCodeError,
                      onChanged: (_) {
                        if (_localCodeError != null) {
                          setState(() => _localCodeError = null);
                        }
                        if (auth.notice != AuthenticationNotice.none) {
                          auth.clearNotice();
                        }
                      },
                      onCompleted: (_) => _verify(),
                    ),
                    if (working) ...[
                      const SizedBox(height: SnaparaSpace.md),
                      LinearProgressIndicator(semanticsLabel: s.authChecking),
                    ],
                    if (displayMessage != null) ...[
                      const SizedBox(height: SnaparaSpace.md),
                      AuthInlineBanner(
                        message: displayMessage,
                        isError: displayIsError,
                        isSuccess:
                            !displayIsError &&
                            auth.notice ==
                                AuthenticationNotice.passwordResetSent,
                      ),
                    ],
                    const SizedBox(height: SnaparaSpace.lg),
                    SnaparaAction(
                      label: s.authVerifyAction,
                      onPressed: working ? null : _verify,
                    ),
                    const SizedBox(height: SnaparaSpace.sm + 2),
                    SnaparaAction(
                      label: auth.resendCooldownSecondsRemaining > 0
                          ? s.authResendCodeCooldown(
                              auth.resendCooldownSecondsRemaining,
                            )
                          : s.authResendCode,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed:
                          (working || auth.resendCooldownSecondsRemaining > 0)
                          ? null
                          : auth.resendPasswordResetCode,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Center(
                child: AuthLinkButton(
                  label: s.authBackToLogIn,
                  onTap: working
                      ? null
                      : () {
                          auth.clearRecoveryFlow();
                          context.go('/sign-in');
                        },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Screen 09 — Reset Password (New Password).
/// Official logo, New Password input with visibility toggle and live validation
/// rules, returning cleanly to Screen 06 (Log In) on success.
class NewPasswordPage extends StatefulWidget {
  const NewPasswordPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends State<NewPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    _password.addListener(_onPasswordEdited);
  }

  void _onPasswordEdited() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _password.removeListener(_onPasswordEdited);
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final newPassword = _password.text;
    _password.clear();
    final completed = await widget.controller.confirmNewPassword(newPassword);
    if (completed && mounted) {
      context.go('/sign-in');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.controller;
    final value = _password.text;

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final working = auth.working;
        final notice = mapAuthNoticeText(s, auth);
        final isError = auth.notice == AuthenticationNotice.failed;

        return SnaparaScaffold(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.sm,
                ),
                child: SnaparaTopBar(
                  leading: SnaparaIconButton(
                    label: s.showcaseBack,
                    icon: Icons.arrow_back_ios_new_rounded,
                    onPressed: working
                        ? null
                        : () {
                            auth.clearNotice();
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/sign-in');
                            }
                          },
                  ),
                  title: s.authNewPasswordTitle,
                  centerTitle: true,
                  trailing: const SizedBox(width: SnaparaSpace.minTarget),
                ),
              ),
              const SnaparaDivider(),
            ],
          ),
          content: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: SnaparaSpace.md),
                const Center(
                  child: SnaparaBrandMark(size: 52, framedOnDark: true),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaHeading(
                  s.authNewPasswordTitle,
                  page: true,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Text(
                  s.authNewPasswordSubtitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText,
                ),
                const SizedBox(height: SnaparaSpace.xl),
                AuthCardSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SnaparaField(
                        label: s.authNewPasswordLabel,
                        externalLabel: true,
                        hintText: '••••••••••••',
                        fillColor: context.palette.surfaceContainerLowest,
                        controller: _password,
                        autofillHints: const [AutofillHints.newPassword],
                        action: TextInputAction.done,
                        obscure: _hidePassword,
                        validator: (input) =>
                            AuthValidators.validateNewPassword(input, s),
                        onSubmitted: (_) => _submit(),
                        suffix: SnaparaIconButton(
                          label: _hidePassword
                              ? s.showcaseShowPassword
                              : s.showcaseHidePassword,
                          icon: _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                        ),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      _PasswordRuleRow(
                        label: s.authPasswordRuleLength,
                        satisfied: AuthValidators.hasMinLength(value),
                      ),
                      const SizedBox(height: SnaparaSpace.xs + 2),
                      _PasswordRuleRow(
                        label: s.authPasswordRuleLetter,
                        satisfied: AuthValidators.hasLetter(value),
                      ),
                      const SizedBox(height: SnaparaSpace.xs + 2),
                      _PasswordRuleRow(
                        label: s.authPasswordRuleNumberOrSymbol,
                        satisfied: AuthValidators.hasDigitOrSymbol(value),
                      ),
                      if (working) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        LinearProgressIndicator(semanticsLabel: s.authChecking),
                      ],
                      if (notice != null && isError) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        AuthInlineBanner(message: notice, isError: true),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaAction(
                        label: s.authSaveNewPasswordAction,
                        onPressed: working ? null : _submit,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Center(
                  child: AuthLinkButton(
                    label: s.authBackToLogIn,
                    onTap: working
                        ? null
                        : () {
                            auth.clearRecoveryFlow();
                            context.go('/sign-in');
                          },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PasswordRuleRow extends StatelessWidget {
  const _PasswordRuleRow({required this.label, required this.satisfied});

  final String label;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    final color = satisfied
        ? context.successInk
        : context.palette.onSurfaceVariant;
    return Row(
      children: [
        Icon(
          satisfied
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: color,
        ),
        const SizedBox(width: SnaparaSpace.sm),
        Expanded(
          child: Text(
            label,
            style: context.metadata.copyWith(
              color: satisfied
                  ? context.palette.onSurface
                  : context.palette.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
