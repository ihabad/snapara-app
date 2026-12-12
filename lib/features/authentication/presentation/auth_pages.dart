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

void _returnToSignIn(BuildContext context, AuthenticationController auth) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/sign-in');
  }
  auth.clearNotice();
}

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
  Widget build(BuildContext context) {
    final isLight = context.palette.brightness == Brightness.light;
    final mark = Image.asset(
      'assets/brand/snapara-symbol-white.png',
      excludeFromSemantics: true,
      width: isLight ? size * 0.72 : size,
      height: isLight ? size * 0.72 : size,
      color: context.palette.primary,
      errorBuilder: (context, error, stack) => DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.primary,
          borderRadius: SnaparaShape.control,
        ),
        child: SizedBox.square(
          dimension: isLight ? size * 0.72 : size,
          child: Icon(
            Icons.camera_enhance_outlined,
            size: size * 0.48,
            color: context.palette.onPrimary,
          ),
        ),
      ),
    );
    if (!isLight) return mark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF111113),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: mark),
      ),
    );
  }
}

class AuthSplashPage extends StatelessWidget {
  const AuthSplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: context.palette.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.gutter,
              vertical: SnaparaSpace.lg,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - SnaparaSpace.xl * 2).clamp(
                  0.0,
                  double.infinity,
                ),
                maxWidth: SnaparaSpace.pageMaxWidth,
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(height: SnaparaSpace.lg),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SnaparaBrandMark(size: 108),
                        const SizedBox(height: SnaparaSpace.lg),
                        Text(
                          s.showcaseBrand,
                          textAlign: TextAlign.center,
                          style: context.pageTitle.copyWith(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.9,
                          ),
                        ),
                        const SizedBox(height: SnaparaSpace.xs + 2),
                        Text(
                          s.showcaseWelcomeTitle,
                          textAlign: TextAlign.center,
                          style: context.secondaryText,
                        ),
                        const SizedBox(
                          height: SnaparaSpace.xxl + SnaparaSpace.md,
                        ),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(
                            value: disableAnimations ? 0.72 : null,
                            strokeWidth: 3.0,
                            color: context.palette.onSurfaceVariant,
                            backgroundColor: context.palette.outlineVariant
                                .withValues(alpha: 0.28),
                            semanticsLabel: s.authChecking,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: SnaparaSpace.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DecoratedBox(
                            decoration: ShapeDecoration(
                              color: context.palette.surfaceContainerLow,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: context.palette.outlineVariant
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: SnaparaSpace.md,
                                vertical: SnaparaSpace.xs + 3,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 15,
                                    color: context.accentInk,
                                  ),
                                  const SizedBox(width: SnaparaSpace.xs + 2),
                                  Flexible(
                                    child: Text(
                                      s.captureEncryptedBadge,
                                      textAlign: TextAlign.center,
                                      style: context.metadata.copyWith(
                                        color: context.palette.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: SnaparaSpace.xs + 2),
                          Text(
                            s.authSplashLocalFirstCaption,
                            textAlign: TextAlign.center,
                            style: context.metadata,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthBrandLockup extends StatelessWidget {
  const _AuthBrandLockup({
    this.preferences,
    this.markSize = 34,
  });

  final PreferencesController? preferences;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final trailing = preferences == null
        ? const SizedBox(width: SnaparaSpace.minTarget)
        : SnaparaIconButton(
            label: s.showcaseLanguage,
            icon: Icons.language_rounded,
            onPressed: () => showSnaparaLanguageSheet(context, preferences!),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
          child: Row(
            children: [
              const SizedBox(width: SnaparaSpace.minTarget),
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SnaparaBrandMark(size: markSize),
                    const SizedBox(width: SnaparaSpace.sm),
                    Flexible(
                      child: Text(
                        s.showcaseBrand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.sectionTitle.copyWith(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(
          s.showcaseWelcomeTitle,
          textAlign: TextAlign.center,
          style: context.secondaryText,
        ),
      ],
    );
  }
}

class _AuthCardContainer extends StatelessWidget {
  const _AuthCardContainer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLow,
      borderRadius: SnaparaShape.surface,
      border: Border.all(
        color: context.palette.outlineVariant.withValues(alpha: 0.65),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(SnaparaSpace.lg),
      child: child,
    ),
  );
}

class _AuthSecurityCallout extends StatelessWidget {
  const _AuthSecurityCallout(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLowest,
      borderRadius: SnaparaShape.control,
      border: Border.all(
        color: context.palette.outlineVariant.withValues(alpha: 0.65),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SnaparaSpace.md + 2,
        vertical: SnaparaSpace.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 2),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: context.palette.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: SnaparaSpace.md),
          Expanded(
            child: Text(
              text,
              style: context.secondaryText.copyWith(
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AuthInlineLinkButton extends StatelessWidget {
  const _AuthInlineLinkButton({
    required this.label,
    required this.onTap,
    required this.color,
    this.underlined = false,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool underlined;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: SnaparaShape.media,
    splashFactory: NoSplash.splashFactory,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: SnaparaSpace.minTarget,
        minWidth: SnaparaSpace.minTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaSpace.xs,
          vertical: SnaparaSpace.sm,
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: context.secondaryText.copyWith(
              color: onTap == null ? context.palette.onSurfaceVariant : color,
              fontWeight: FontWeight.w600,
              decoration: underlined ? TextDecoration.underline : null,
              decorationColor: color,
            ),
          ),
        ),
      ),
    ),
  );
}

class CredentialsPage extends StatefulWidget {
  const CredentialsPage({
    required this.controller,
    required this.registerMode,
    this.preferences,
    super.key,
  });

  final AuthenticationController controller;
  final bool registerMode;
  final PreferencesController? preferences;

  @override
  State<CredentialsPage> createState() => _CredentialsPageState();
}

class _CredentialsPageState extends State<CredentialsPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final password = _password.text;
    _password.clear();
    _confirmPassword.clear();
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
      return s.authResetLinkSent;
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

        if (widget.registerMode) {
          return _buildCreateAccountScaffold(
            context,
            s: s,
            auth: auth,
            working: working,
            notice: notice,
          );
        }
        return _buildSignInScaffold(
          context,
          s: s,
          auth: auth,
          working: working,
          notice: notice,
        );
      },
    );
  }

  static final _letterPattern = RegExp(r'\p{L}', unicode: true);
  static final _digitOrSymbolPattern = RegExp(r'[\d\W_]');

  static String? _validateRegistrationPassword(
    String? input,
    AppLocalizations s,
  ) {
    final value = input ?? '';
    if (value.isEmpty) return s.authPasswordRequired;
    if (value.length < 8 ||
        !_letterPattern.hasMatch(value) ||
        !_digitOrSymbolPattern.hasMatch(value)) {
      return s.authWeakPassword;
    }
    return null;
  }

  Widget _buildSignInScaffold(
    BuildContext context, {
    required AppLocalizations s,
    required AuthenticationController auth,
    required bool working,
    required String? notice,
  }) => SnaparaScaffold(
    content: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaSpace.xl),
          _AuthBrandLockup(
            preferences: widget.preferences,
            markSize: 34,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          _AuthCardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.authSignInButton,
                  textAlign: TextAlign.center,
                  style: context.sectionTitle.copyWith(fontSize: 22),
                ),
                const SizedBox(height: SnaparaSpace.lg),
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
                      _emailPattern.hasMatch(input?.trim() ?? '')
                      ? null
                      : s.authEmailRequired,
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
                const SizedBox(height: SnaparaSpace.xs),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _AuthInlineLinkButton(
                    label: s.authForgotPasswordTitle,
                    color: context.palette.onSurfaceVariant,
                    onTap: working
                        ? null
                        : () {
                            auth.clearNotice();
                            context.push('/reset-password');
                          },
                  ),
                ),
                if (working) ...[
                  const SizedBox(height: SnaparaSpace.sm),
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                ],
                if (notice != null) ...[
                  const SizedBox(height: SnaparaSpace.sm),
                  Semantics(
                    liveRegion: true,
                    child: _AuthSecurityCallout(notice),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.md),
                SnaparaAction(
                  label: s.authSignInButton,
                  onPressed: working ? null : _submit,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Center(
                  child: _AuthInlineLinkButton(
                    label: s.authCreateAccountButton,
                    color: context.palette.onSurfaceVariant,
                    onTap: working
                        ? null
                        : () {
                            auth.clearNotice();
                            context.push('/register');
                          },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          Center(
            child: SnaparaStatus(
              s.authSplashPrivacyFooter,
              icon: Icons.lock_outline_rounded,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildCreateAccountScaffold(
    BuildContext context, {
    required AppLocalizations s,
    required AuthenticationController auth,
    required bool working,
    required String? notice,
  }) => SnaparaScaffold(
    header: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.sm),
          child: SnaparaTopBar(
            leading: SnaparaIconButton(
              label: s.showcaseBack,
              icon: Icons.arrow_back_ios_new_rounded,
              onPressed: working ? null : () => _returnToSignIn(context, auth),
            ),
            title: s.authCreateAccountButton,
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
          const SizedBox(height: SnaparaSpace.lg),
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.palette.surfaceContainerLow,
                borderRadius: SnaparaShape.surface,
                border: Border.all(
                  color: context.palette.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
              child: const SizedBox.square(
                dimension: 56,
                child: Center(child: SnaparaBrandMark(size: 34)),
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.xl),
          _AuthCardContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaField(
                  label: s.authEmail,
                  externalLabel: true,
                  hintText: s.authEmailShortPlaceholder,
                  fillColor: context.palette.surfaceContainerLowest,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  action: TextInputAction.next,
                  validator: (input) =>
                      _emailPattern.hasMatch(input?.trim() ?? '')
                      ? null
                      : s.authEmailRequired,
                ),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaField(
                  label: s.authPassword,
                  externalLabel: true,
                  hintText: '••••••••••••',
                  fillColor: context.palette.surfaceContainerLowest,
                  controller: _password,
                  autofillHints: const [AutofillHints.newPassword],
                  action: TextInputAction.next,
                  obscure: _hidePassword,
                  validator: (input) =>
                      _validateRegistrationPassword(input, s),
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
                SnaparaField(
                  label: s.authConfirmPasswordLabel,
                  externalLabel: true,
                  hintText: '••••••••••••',
                  fillColor: context.palette.surfaceContainerLowest,
                  controller: _confirmPassword,
                  autofillHints: const [AutofillHints.newPassword],
                  action: TextInputAction.done,
                  obscure: _hideConfirmPassword,
                  validator: (input) {
                    final value = input ?? '';
                    if (value.isEmpty) return s.authPasswordRequired;
                    if (value != _password.text) return s.authPasswordsDoNotMatch;
                    return null;
                  },
                  onSubmitted: (_) => _submit(),
                  suffix: SnaparaIconButton(
                    label: _hideConfirmPassword
                        ? s.showcaseShowPassword
                        : s.showcaseHidePassword,
                    icon: _hideConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    onPressed: () => setState(
                      () => _hideConfirmPassword = !_hideConfirmPassword,
                    ),
                  ),
                ),
                if (working) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  LinearProgressIndicator(semanticsLabel: s.authChecking),
                ],
                if (notice != null) ...[
                  const SizedBox(height: SnaparaSpace.md),
                  Semantics(
                    liveRegion: true,
                    child: _AuthSecurityCallout(notice),
                  ),
                ],
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaAction(
                  label: s.authCreateAccountButton,
                  onPressed: working ? null : _submit,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  children: [
                    Text(s.authHaveAccountPrompt, style: context.secondaryText),
                    _AuthInlineLinkButton(
                      label: s.authSignInButton,
                      color: context.accentInk,
                      onTap: working ? null : () => _returnToSignIn(context, auth),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Center(
            child: SnaparaStatus(
              s.authSplashPrivacyFooter,
              icon: Icons.lock_outline_rounded,
            ),
          ),
        ],
      ),
    ),
  );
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
          AuthenticationNotice.passwordResetSent => s.authResetLinkSent,
          AuthenticationNotice.failed => switch (auth.failureReason) {
            AuthFailureReason.network => s.authNetworkError,
            AuthFailureReason.tooManyRequests => s.authTooManyRequests,
            _ => s.authRequestFailed,
          },
          _ => null,
        };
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
                        : () => _returnToSignIn(context, auth),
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
                const SizedBox(height: SnaparaSpace.lg),
                const _AuthBrandLockup(markSize: 32),
                const SizedBox(height: SnaparaSpace.xl),
                SnaparaHeading(
                  s.authResetHeading,
                  page: true,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SnaparaSpace.xs + 2),
                Text(
                  s.authResetSubtitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText,
                ),
                const SizedBox(height: SnaparaSpace.xl),
                _AuthCardContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SnaparaField(
                        label: s.authEmailAddressLabel,
                        externalLabel: true,
                        hintText: s.authEmailPlaceholder,
                        fillColor: context.palette.surfaceContainerLowest,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        action: TextInputAction.done,
                        validator: (input) => RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(input?.trim() ?? '')
                            ? null
                            : s.authEmailRequired,
                        onSubmitted: (_) => _submit(),
                      ),
                      if (working) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        LinearProgressIndicator(semanticsLabel: s.authChecking),
                      ],
                      if (notice != null) ...[
                        const SizedBox(height: SnaparaSpace.md),
                        Semantics(
                          liveRegion: true,
                          child: _AuthSecurityCallout(notice),
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      SnaparaAction(
                        label: s.authSendResetLink,
                        onPressed: working ? null : _submit,
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      _AuthSecurityCallout(s.authResetSecurityNote),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                Center(
                  child: _AuthInlineLinkButton(
                    label: s.authBackToSignInLink,
                    color: context.accentInk,
                    underlined: true,
                    onTap: working ? null : () => _returnToSignIn(context, auth),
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
        final isInitialSplash =
            auth.stage == AuthenticationStage.checking ||
            auth.stage == AuthenticationStage.signedOut ||
            (auth.stage == AuthenticationStage.verified &&
                accountBoundary.stage == AccountBoundaryStage.loading);
        if (isInitialSplash) {
          return const AuthSplashPage();
        }

        final working = auth.working;
        final (String title, String message, bool showResend, VoidCallback? retry) =
            switch ((auth.stage, accountBoundary.stage)) {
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
              (_, _) => (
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

        final isUnverified = auth.stage == AuthenticationStage.unverified;
        final palette = context.palette;

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SnaparaSpace.minTarget,
                ),
                child: Row(
                  children: [
                    BackButton(onPressed: auth.working ? null : auth.signOut),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isUnverified
                                ? s.verifyEmailHeading
                                : s.showcaseBrand,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: context.readingText.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 12,
                                color: palette.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  s.captureEncryptedBadge,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.metadata.copyWith(
                                    color: palette.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: s.authSignOut,
                      icon: const Icon(Icons.person_outline_rounded, size: 20),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(SnaparaSpace.minTarget),
                      ),
                      onPressed: auth.working ? null : auth.signOut,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Center(
                child: Column(
                  children: [
                    const SnaparaBrandMark(size: 48),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.showcaseBrand,
                      style: context.sectionTitle.copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.showcaseWelcomeTitle,
                      textAlign: TextAlign.center,
                      style: context.metadata.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),
              _AuthCardContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isUnverified) ...[
                      SnaparaHeading(
                        s.verifyYourEmailCardTitle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: SnaparaSpace.sm),
                      Text(
                        s.verifyEmailCardBody,
                        textAlign: TextAlign.center,
                        style: context.secondaryText,
                      ),
                      if (auth.email != null) ...[
                        const SizedBox(height: SnaparaSpace.xs),
                        Text(
                          auth.email!,
                          textAlign: TextAlign.center,
                          style: context.metadata.copyWith(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.lg),
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.surfaceContainerHigh,
                            borderRadius: SnaparaShape.surface,
                            boxShadow: [
                              BoxShadow(
                                color: palette.primary.withValues(alpha: 0.18),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.mark_email_read_outlined,
                            size: 38,
                            color: palette.primary,
                          ),
                        ),
                      ),
                    ] else ...[
                      SnaparaHeading(
                        title,
                        page: true,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: context.readingText,
                      ),
                    ],
                    const SizedBox(height: SnaparaSpace.lg),
                    if (working) ...[
                      LinearProgressIndicator(semanticsLabel: s.authChecking),
                      const SizedBox(height: SnaparaSpace.md),
                    ],
                    if (notice != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: SnaparaStatus(
                          notice,
                          icon: auth.notice ==
                                  AuthenticationNotice.verificationSent
                              ? Icons.mark_email_read_outlined
                              : Icons.info_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                    ],
                    if (isUnverified && showResend) ...[
                      SnaparaAction(
                        label: auth.resendCooldownSecondsRemaining > 0
                            ? s.authResendVerificationCooldown(
                                auth.resendCooldownSecondsRemaining,
                              )
                            : s.authResendVerification,
                        onPressed:
                            (working ||
                                auth.resendCooldownSecondsRemaining > 0)
                            ? null
                            : auth.resendVerification,
                      ),
                      if (retry != null) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        SnaparaAction(
                          label: s.authCheckAgain,
                          kind: SnaparaActionStyle.secondary,
                          outlined: true,
                          onPressed: working ? null : retry,
                        ),
                      ],
                      const SizedBox(height: SnaparaSpace.md),
                      Text(
                        s.verifySpamHint,
                        textAlign: TextAlign.center,
                        style: context.metadata.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ] else ...[
                      if (retry != null)
                        SnaparaAction(
                          label: s.labRetry,
                          onPressed: working ? null : retry,
                        ),
                      if (showResend) ...[
                        const SizedBox(height: SnaparaSpace.sm),
                        SnaparaAction(
                          label: auth.resendCooldownSecondsRemaining > 0
                              ? s.authResendVerificationCooldown(
                                  auth.resendCooldownSecondsRemaining,
                                )
                              : s.authResendVerification,
                          kind: SnaparaActionStyle.secondary,
                          onPressed:
                              (working ||
                                  auth.resendCooldownSecondsRemaining > 0)
                              ? null
                              : auth.resendVerification,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.lg,
                    vertical: SnaparaSpace.sm,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: palette.primary.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: palette.primary,
                      ),
                      const SizedBox(width: SnaparaSpace.sm),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.captureEncryptedBadge,
                              style: context.metadata.copyWith(
                                color: palette.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              s.authSplashLocalFirstCaption,
                              style: context.metadata.copyWith(
                                color: palette.onSurfaceVariant,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
