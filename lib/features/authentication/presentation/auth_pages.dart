import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../domain/account_boundary.dart';
import 'account_boundary_controller.dart';
import 'authentication_controller.dart';

Future<void> showSnaparaLanguageSheet(
  BuildContext context,
  PreferencesController preferences,
) async {
  final strings = AppLocalizations.of(context);
  final current = preferences.locale;
  final options = <(Locale?, String)>[
    (null, strings.languageSystem),
    (const Locale('en'), 'English'),
    (const Locale('es'), 'Español'),
    (const Locale('th'), 'ไทย'),
    (const Locale('id'), 'Bahasa Indonesia'),
    (const Locale('vi'), 'Tiếng Việt'),
    (const Locale('pt', 'BR'), 'Português (Brasil)'),
  ];
  final selected = await showSnaparaSheet<(Locale?,)>(
    context,
    title: strings.showcaseLanguage,
    closeLabel: strings.showcaseClose,
    builder: (sheetContext) => SnaparaGroup(
      surface: false,
      rows: [
        for (final (locale, label) in options)
          Semantics(
            selected: current == locale,
            child: SnaparaRow(
              icon: current == locale
                  ? Icons.check_rounded
                  : Icons.language_rounded,
              title: label,
              onTap: () => Navigator.pop(sheetContext, (locale,)),
            ),
          ),
      ],
    ),
  );
  if (selected != null) {
    await preferences.setLocale(selected.$1);
  }
}

class SnaparaBrandMark extends StatelessWidget {
  const SnaparaBrandMark({this.size = 56, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/snapara-symbol-white.png',
    excludeFromSemantics: true,
    width: size,
    height: size,
    color: context.palette.primary,
    errorBuilder: (context, error, stack) => DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.primary,
        borderRadius: SnaparaShape.control,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Icon(
          Icons.camera_enhance_outlined,
          size: size * 0.54,
          color: context.palette.onPrimary,
        ),
      ),
    ),
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({required this.preferences, super.key});

  final PreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final topSpace = (MediaQuery.sizeOf(context).height * .06).clamp(
      12.0,
      56.0,
    );
    return SnaparaScaffold(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SnaparaAction(
              label: s.showcaseLanguage,
              icon: Icons.language_rounded,
              kind: SnaparaActionStyle.plain,
              onPressed: () => showSnaparaLanguageSheet(context, preferences),
            ),
          ),
          SizedBox(height: topSpace),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: SnaparaBrandMark(size: 64),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Text(s.showcaseBrand, style: context.sectionTitle),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaHeading(s.showcaseWelcomeTitle, page: true),
          const SizedBox(height: SnaparaSpace.md),
          Text(s.showcaseWelcomeBody, style: context.secondaryText),
          const SizedBox(height: SnaparaSpace.xxl),
          SnaparaAction(
            label: s.authRegister,
            onPressed: () => context.push('/register'),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaAction(
            label: s.authSignIn,
            kind: SnaparaActionStyle.secondary,
            onPressed: () => context.push('/sign-in'),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          SnaparaStatus(
            s.privacyGuaranteeBody,
            icon: Icons.lock_outline_rounded,
          ),
        ],
      ),
    );
  }
}

class CredentialsPage extends StatefulWidget {
  const CredentialsPage({
    required this.controller,
    required this.registerMode,
    super.key,
  });

  final AuthenticationController controller;
  final bool registerMode;

  @override
  State<CredentialsPage> createState() => _CredentialsPageState();
}

class _CredentialsPageState extends State<CredentialsPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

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
    if (widget.registerMode) {
      await widget.controller.register(email, password);
    } else {
      await widget.controller.signIn(email, password);
    }
  }

  String? _noticeText(AppLocalizations s, AuthenticationController auth) {
    if (auth.notice == AuthenticationNotice.none) return null;
    if (auth.notice == AuthenticationNotice.verificationSent) {
      return s.authVerificationSent;
    }
    if (auth.notice == AuthenticationNotice.passwordResetSent) {
      return s.authResetSent;
    }
    return switch (auth.failureReason) {
      AuthFailureReason.invalidCredentials => s.authInvalidCredentials,
      AuthFailureReason.emailInUse => s.authEmailInUse,
      AuthFailureReason.weakPassword => s.authWeakPassword,
      AuthFailureReason.tooManyRequests => s.authTooManyRequests,
      AuthFailureReason.network => s.authNetworkError,
      AuthFailureReason.providerUnavailable => s.authProviderUnavailable,
      _ => s.authRequestFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.controller;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final working = auth.working;
        final notice = _noticeText(s, auth);
        return SnaparaScaffold(
          content: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaTopBar(
                  leading: BackButton(
                    onPressed: working
                        ? null
                        : () {
                            auth.clearNotice();
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/welcome');
                            }
                          },
                  ),
                  trailing: const Padding(
                    padding: EdgeInsetsDirectional.only(end: 4),
                    child: SnaparaBrandMark(size: 28),
                  ),
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaHeading(
                  widget.registerMode ? s.authRegister : s.showcaseSignInTitle,
                  page: true,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Text(s.showcaseSignInBody, style: context.secondaryText),
                const SizedBox(height: SnaparaSpace.xl),
                SnaparaAction(
                  label: s.showcaseApple,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: working ? null : auth.signInWithApple,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaAction(
                  label: s.showcaseGoogle,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: working ? null : auth.signInWithGoogle,
                ),
                const SizedBox(height: SnaparaSpace.xl),
                Row(
                  children: [
                    const Expanded(child: SnaparaDivider()),
                    const SizedBox(width: SnaparaSpace.sm),
                    Flexible(
                      flex: 3,
                      child: Text(
                        s.showcaseOrEmail,
                        style: context.metadata,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(width: SnaparaSpace.sm),
                    const Expanded(child: SnaparaDivider()),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaField(
                  label: s.authEmail,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  action: TextInputAction.next,
                  validator: (input) =>
                      _emailPattern.hasMatch(input?.trim() ?? '')
                      ? null
                      : s.authEmailRequired,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaField(
                  label: s.authPassword,
                  controller: _password,
                  action: TextInputAction.done,
                  obscure: _hidePassword,
                  validator: (input) =>
                      (input ?? '').isEmpty ? s.authPasswordRequired : null,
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
                const SizedBox(height: SnaparaSpace.lg),
                if (working) ...[
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                if (notice != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: SnaparaSurface(
                      child: Text(notice, style: context.readingText),
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                SnaparaAction(
                  label: widget.registerMode ? s.authRegister : s.authSignIn,
                  onPressed: working ? null : _submit,
                ),
                const SizedBox(height: SnaparaSpace.xs),
                if (!widget.registerMode)
                  Align(
                    child: SnaparaAction(
                      label: s.authResetPassword,
                      kind: SnaparaActionStyle.plain,
                      onPressed: working
                          ? null
                          : () {
                              auth.clearNotice();
                              context.push('/reset-password');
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

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({required this.controller, super.key});

  final AuthenticationController controller;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await widget.controller.resetPassword(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final auth = widget.controller;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final working = auth.working;
        final notice = switch (auth.notice) {
          AuthenticationNotice.passwordResetSent => s.authResetSent,
          AuthenticationNotice.failed => switch (auth.failureReason) {
            AuthFailureReason.network => s.authNetworkError,
            AuthFailureReason.tooManyRequests => s.authTooManyRequests,
            _ => s.authRequestFailed,
          },
          _ => null,
        };
        return SnaparaScaffold(
          content: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaTopBar(
                  leading: BackButton(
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
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaHeading(s.authResetTitle, page: true),
                const SizedBox(height: SnaparaSpace.sm),
                Text(s.authResetBody, style: context.secondaryText),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaField(
                  label: s.authEmail,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  action: TextInputAction.done,
                  validator: (input) =>
                      RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      ).hasMatch(input?.trim() ?? '')
                      ? null
                      : s.authEmailRequired,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                if (working) ...[
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                if (notice != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: SnaparaSurface(
                      child: Text(notice, style: context.readingText),
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                SnaparaAction(
                  label: s.authResetPassword,
                  onPressed: working ? null : _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class VerifyAndStatusPage extends StatelessWidget {
  const VerifyAndStatusPage({
    required this.auth,
    required this.accountBoundary,
    super.key,
  });

  final AuthenticationController auth;
  final AccountBoundaryController accountBoundary;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([auth, accountBoundary]),
      builder: (context, _) {
        final working =
            auth.working ||
            auth.stage == AuthenticationStage.checking ||
            (auth.stage == AuthenticationStage.verified &&
                accountBoundary.stage == AccountBoundaryStage.loading);

        final (String title, String message, bool showResend, VoidCallback? retry) =
            switch ((auth.stage, accountBoundary.stage)) {
              (AuthenticationStage.checking, _) => (
                s.showcaseBrand,
                s.authChecking,
                false,
                null,
              ),
              (AuthenticationStage.unverified, _) => (
                s.showcaseBrand,
                s.authVerifyPrompt,
                true,
                auth.refresh,
              ),
              (AuthenticationStage.unavailable, _) => (
                s.authAccountUnavailable,
                s.authUnavailable,
                false,
                auth.refresh,
              ),
              (AuthenticationStage.verified, AccountBoundaryStage.loading) => (
                s.showcaseBrand,
                s.authChecking,
                false,
                null,
              ),
              (AuthenticationStage.verified, AccountBoundaryStage.blocked) => (
                s.authAccountBlockedTitle,
                switch (accountBoundary.summary?.status) {
                  AccountStatus.suspended => s.authAccountSuspended,
                  AccountStatus.deletionPending => s.authAccountDeletionPending,
                  _ => s.authAccountUnprovisioned,
                },
                false,
                accountBoundary.retry,
              ),
              (AuthenticationStage.verified, _) => (
                s.authAccountBlockedTitle,
                s.authAccountUnavailable,
                false,
                accountBoundary.retry,
              ),
              (AuthenticationStage.signedOut, _) => (
                s.authChecking,
                s.authChecking,
                false,
                null,
              ),
            };

        final notice = switch (auth.notice) {
          AuthenticationNotice.verificationSent => s.authVerificationSent,
          AuthenticationNotice.failed => s.authRequestFailed,
          _ => null,
        };

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: SnaparaSpace.lg),
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: SnaparaBrandMark(size: 46),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaHeading(title, page: true),
              const SizedBox(height: SnaparaSpace.md),
              Text(message, style: context.readingText),
              const SizedBox(height: SnaparaSpace.xl),
              if (working) ...[
                LinearProgressIndicator(semanticsLabel: s.authChecking),
                const SizedBox(height: SnaparaSpace.lg),
              ],
              if (notice != null) ...[
                Semantics(
                  liveRegion: true,
                  child: SnaparaSurface(
                    child: Text(notice, style: context.readingText),
                  ),
                ),
                const SizedBox(height: SnaparaSpace.md),
              ],
              if (retry != null)
                SnaparaAction(
                  label: auth.stage == AuthenticationStage.unverified
                      ? s.authCheckAgain
                      : s.labRetry,
                  onPressed: working ? null : retry,
                ),
              if (showResend) ...[
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaAction(
                  label: s.authResendVerification,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: working ? null : auth.resendVerification,
                ),
              ],
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaAction(
                label: s.authSignOut,
                kind: SnaparaActionStyle.plain,
                onPressed: auth.working ? null : auth.signOut,
              ),
            ],
          ),
        );
      },
    );
  }
}
