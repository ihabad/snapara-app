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

/// Screen 04 — Create Account.
/// Exactly 3 inputs: Name, Email, and Password (with visibility toggle) —
/// no Full Name and no Confirm Password. Includes Create Account, Continue with
/// Apple, Continue with Google (no Facebook), Terms/Privacy links, and Log In.
class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.controller.draftRegistrationName ?? '',
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.controller.draftRegistrationEmail ?? '',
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
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    _password.clear();
    await widget.controller.register(email, password, displayName: name);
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
                  title: s.welcomeCreateAccount,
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
                AuthCardSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SnaparaField(
                        label: s.authNameLabel,
                        externalLabel: true,
                        hintText: s.authNamePlaceholder,
                        fillColor: context.palette.surfaceContainerLowest,
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        action: TextInputAction.next,
                        validator: (input) =>
                            AuthValidators.validateName(input, s),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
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
                      if (working) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        LinearProgressIndicator(semanticsLabel: s.authChecking),
                      ],
                      if (notice != null) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        AuthInlineBanner(message: notice, isError: isError),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaAction(
                        label: s.welcomeCreateAccount,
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
                const SizedBox(height: SnaparaSpace.lg),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  runSpacing: 0,
                  children: [
                    Text(
                      s.authLegalNoticePrefix.trim(),
                      textAlign: TextAlign.center,
                      style: context.metadata,
                    ),
                    AuthLinkButton(
                      label: s.authTermsOfService,
                      color: context.palette.onSurface,
                      underlined: true,
                      onTap: working
                          ? null
                          : () => showAuthLegalSheet(
                              context,
                              title: s.authTermsOfService,
                              body: s.aboutTermsBody,
                            ),
                    ),
                    Text(s.authAgreeAnd.trim(), style: context.metadata),
                    AuthLinkButton(
                      label: s.authPrivacyPolicy,
                      color: context.palette.onSurface,
                      underlined: true,
                      onTap: working
                          ? null
                          : () => showAuthLegalSheet(
                              context,
                              title: s.authPrivacyPolicy,
                              body: s.aboutPrivacyPolicyBody,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.xs),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  children: [
                    Text(s.authHaveAccountPrompt, style: context.secondaryText),
                    AuthLinkButton(
                      label: s.authLogInButton,
                      onTap: working
                          ? null
                          : () {
                              auth.clearNotice();
                              context.go('/sign-in');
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
