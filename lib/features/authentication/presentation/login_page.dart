import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'auth_shared.dart';
import 'authentication_controller.dart';

/// Screen 06 — Log In.
/// Official logo, Email & Password (with visibility toggle), Forgot Password,
/// Log In, Continue with Apple & Continue with Google (no Facebook), and
/// Create Account link.
class LoginPage extends StatefulWidget {
  const LoginPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(
    text: widget.controller.draftLoginEmail ?? '',
  );
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.consumePendingSignedOutRoute();
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final password = _password.text;
    _password.clear();
    await widget.controller.signIn(email, password);
  }

  void _back() {
    widget.controller.clearNotice();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/welcome');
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
        final isSuccess =
            auth.notice == AuthenticationNotice.passwordResetCompleted;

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
                    onPressed: working ? null : _back,
                  ),
                  title: s.authLogInHeading,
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
                Center(
                  child: Column(
                    children: [
                      const SnaparaBrandMark(size: 52, framedOnDark: true),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(
                        s.showcaseWelcomeTitle,
                        textAlign: TextAlign.center,
                        style: context.secondaryText,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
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
                        action: TextInputAction.next,
                        validator: (input) =>
                            AuthValidators.validateEmail(input, s),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      SnaparaField(
                        label: s.authPassword,
                        externalLabel: true,
                        hintText: '••••••••••••',
                        fillColor: context.palette.surfaceContainerLowest,
                        controller: _password,
                        autofillHints: const [AutofillHints.password],
                        action: TextInputAction.done,
                        obscure: _hidePassword,
                        validator: (input) => (input ?? '').isEmpty
                            ? s.authPasswordRequired
                            : null,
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
                      const SizedBox(height: SnaparaSpace.xs),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: AuthLinkButton(
                          label: s.authForgotPasswordTitle,
                          color: context.palette.onSurfaceVariant,
                          onTap: working
                              ? null
                              : () {
                                  auth.clearNotice();
                                  context.push('/forgot-password');
                                },
                        ),
                      ),
                      if (working) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        LinearProgressIndicator(semanticsLabel: s.authChecking),
                      ],
                      if (notice != null) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        AuthInlineBanner(
                          message: notice,
                          isError: isError,
                          isSuccess: isSuccess,
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.md),
                      SnaparaAction(
                        label: s.authLogInButton,
                        onPressed: working ? null : _submit,
                      ),
                      const SizedBox(height: SnaparaSpace.lg),
                      AuthOrDivider(label: s.authOrDivider),
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaProviderButton(
                        provider: SnaparaAuthProvider.apple,
                        label: s.authContinueWithApple,
                        onPressed: working ? null : auth.signInWithApple,
                      ),
                      const SizedBox(height: SnaparaSpace.sm + 2),
                      SnaparaProviderButton(
                        provider: SnaparaAuthProvider.google,
                        label: s.authContinueWithGoogle,
                        onPressed: working ? null : auth.signInWithGoogle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  children: [
                    Text(s.authNoAccountPrompt, style: context.secondaryText),
                    AuthLinkButton(
                      label: s.welcomeCreateAccount,
                      onTap: working
                          ? null
                          : () {
                              auth.clearNotice();
                              context.go('/register');
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
