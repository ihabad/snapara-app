import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/centered_content.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'authentication_controller.dart';

class LocalAuthenticationPage extends StatefulWidget {
  const LocalAuthenticationPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<LocalAuthenticationPage> createState() =>
      _LocalAuthenticationPageState();
}

class _LocalAuthenticationPageState extends State<LocalAuthenticationPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _emailMissing = false;
  bool _passwordMissing = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validatedEmail({required bool requiresPassword}) {
    final email = _email.text.trim();
    setState(() {
      _emailMissing = !RegExp(
        r'^[^@\s]+@[^@\s]+\.test$',
        caseSensitive: false,
      ).hasMatch(email);
      _passwordMissing = requiresPassword && _password.text.isEmpty;
    });
    return _emailMissing || _passwordMissing ? null : email;
  }

  Future<void> _submit(Future<void> Function(String, String) action) async {
    final email = _validatedEmail(requiresPassword: true);
    if (email == null) return;
    final password = _password.text;
    _password.clear();
    await action(email, password);
  }

  Future<void> _reset() async {
    final email = _validatedEmail(requiresPassword: false);
    if (email != null) await widget.controller.resetPassword(email);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final auth = widget.controller;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final enabled = !auth.working;
        final content = switch (auth.stage) {
          AuthenticationStage.checking => [Text(strings.authChecking)],
          AuthenticationStage.signedOut => [
            Text(strings.authLocalEmailHint),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              enabled: enabled,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: strings.authEmail,
                errorText: _emailMissing
                    ? strings.authLocalEmailRequired
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              enabled: enabled,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: strings.authPassword,
                errorText: _passwordMissing
                    ? strings.authPasswordRequired
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: enabled ? () => _submit(auth.signIn) : null,
              child: Text(strings.authSignIn),
            ),
            OutlinedButton(
              onPressed: enabled ? () => _submit(auth.register) : null,
              child: Text(strings.authRegister),
            ),
            TextButton(
              onPressed: enabled ? _reset : null,
              child: Text(strings.authResetPassword),
            ),
          ],
          AuthenticationStage.unverified || AuthenticationStage.unavailable => [
            Text(
              auth.stage == AuthenticationStage.unverified
                  ? strings.authVerifyPrompt
                  : strings.authUnavailable,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: enabled ? auth.refresh : null,
              child: Text(strings.authCheckAgain),
            ),
            if (auth.stage == AuthenticationStage.unverified)
              TextButton(
                onPressed: enabled ? auth.resendVerification : null,
                child: Text(strings.authResendVerification),
              ),
            TextButton(
              onPressed: enabled ? auth.signOut : null,
              child: Text(strings.authSignOut),
            ),
          ],
          AuthenticationStage.verified => [Text(strings.authVerified)],
        };
        final notice = switch (auth.notice) {
          AuthenticationNotice.none => null,
          AuthenticationNotice.failed => strings.authRequestFailed,
          AuthenticationNotice.verificationSent => strings.authVerificationSent,
          AuthenticationNotice.passwordResetSent => strings.authResetSent,
          AuthenticationNotice.passwordResetCompleted =>
            strings.authPasswordResetComplete,
        };
        return AppPage(
          title: strings.authLocalTitle,
          body: CenteredContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...content,
                if (auth.working || auth.stage == AuthenticationStage.checking)
                  const LinearProgressIndicator(),
                if (notice != null)
                  Semantics(liveRegion: true, child: Text(notice)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class LocalVerifiedPage extends StatelessWidget {
  const LocalVerifiedPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppPage(
      title: strings.authLocalTitle,
      body: CenteredContent(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.authVerified),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: controller.signOut,
              child: Text(strings.authSignOut),
            ),
          ],
        ),
      ),
    );
  }
}
