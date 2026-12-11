import 'package:flutter/gestures.dart';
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

Future<void> _showAuthLegalSheet(
  BuildContext context, {
  required String title,
  required String body,
}) {
  final s = AppLocalizations.of(context);
  return showSnaparaSheet<void>(
    context,
    title: title,
    closeLabel: s.showcaseClose,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.only(bottom: SnaparaSpace.sm),
      child: Text(body, style: sheetContext.readingText),
    ),
  );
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
                        const SizedBox(height: SnaparaSpace.xxl + SnaparaSpace.md),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: CircularProgressIndicator(
                            value: disableAnimations ? 0.72 : null,
                            strokeWidth: 3.2,
                            color: context.accentInk,
                            backgroundColor: context.palette.outlineVariant
                                .withValues(alpha: 0.28),
                            semanticsLabel: s.authChecking,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: SnaparaSpace.xxl),
                      child: SnaparaStatus(
                        s.authSplashPrivacyFooter,
                        icon: Icons.lock_outline_rounded,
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

class _AuthBrandHeader extends StatelessWidget {
  const _AuthBrandHeader({
    this.showBack = false,
    this.onBack,
    this.preferences,
    this.stacked = false,
    this.markSize = 30,
  });

  final bool showBack;
  final VoidCallback? onBack;
  final PreferencesController? preferences;
  final bool stacked;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    if (stacked) {
      return Column(
        children: [
          SnaparaBrandMark(size: markSize),
          const SizedBox(height: SnaparaSpace.sm),
          Text(
            s.showcaseBrand,
            textAlign: TextAlign.center,
            style: context.sectionTitle.copyWith(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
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

    final leading = showBack
        ? SnaparaIconButton(
            label: s.showcaseBack,
            icon: Icons.arrow_back_ios_new_rounded,
            onPressed: onBack,
          )
        : const SizedBox(width: SnaparaSpace.minTarget);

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
              leading,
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
                          fontSize: 24,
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

class _AuthEncryptionCard extends StatelessWidget {
  const _AuthEncryptionCard(this.text);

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
              size: 18,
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

class _AuthOrDivider extends StatelessWidget {
  const _AuthOrDivider(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: SnaparaDivider()),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.md),
        child: Text(
          label,
          style: context.secondaryText.copyWith(fontSize: 13),
        ),
      ),
      const Expanded(child: SnaparaDivider()),
    ],
  );
}

class _AuthProviderButton extends StatelessWidget {
  const _AuthProviderButton({
    required this.label,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SnaparaAction(
      label: label,
      leading: leading,
      kind: SnaparaActionStyle.secondary,
      outlined: true,
      onPressed: onPressed,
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
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _acceptedTerms = false;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = _openTerms;
    _privacyTap = TapGestureRecognizer()..onTap = _openPrivacy;
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _displayName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _openTerms() {
    final s = AppLocalizations.of(context);
    _showAuthLegalSheet(
      context,
      title: s.authTermsOfService,
      body: s.authTermsSummary,
    );
  }

  void _openPrivacy() {
    final s = AppLocalizations.of(context);
    _showAuthLegalSheet(
      context,
      title: s.authPrivacyPolicy,
      body: s.privacyTransparencyBody,
    );
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final password = _password.text;
    final displayName = _displayName.text.trim();
    _password.clear();
    _confirmPassword.clear();
    if (widget.registerMode) {
      await widget.controller.register(
        email,
        password,
        displayName: displayName,
      );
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

  Widget _appleIcon(BuildContext context) => Image.asset(
    'assets/showcase/providers/apple-white.png',
    width: 18,
    height: 18,
    color: context.palette.onSurface,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stack) =>
        Icon(Icons.apple, size: 20, color: context.palette.onSurface),
  );

  Widget _googleIcon(BuildContext context) => Image.asset(
    'assets/showcase/providers/google-g.png',
    width: 18,
    height: 18,
    excludeFromSemantics: true,
    errorBuilder: (context, error, stack) => Icon(
      Icons.g_mobiledata_rounded,
      size: 22,
      color: context.palette.onSurface,
    ),
  );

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
                if (widget.registerMode)
                  _AuthBrandHeader(
                    showBack: true,
                    markSize: 28,
                    onBack: working
                        ? null
                        : () => _returnToSignIn(context, auth),
                  )
                else
                  _AuthBrandHeader(
                    preferences: widget.preferences,
                    markSize: 30,
                  ),
                SizedBox(
                  height: widget.registerMode
                      ? SnaparaSpace.lg
                      : SnaparaSpace.xl,
                ),
                SnaparaHeading(
                  widget.registerMode
                      ? s.authCreateAccountHeading
                      : s.authSignInHeading,
                  page: true,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SnaparaSpace.xs + 2),
                Text(
                  widget.registerMode
                      ? s.authCreateAccountSubtitle
                      : s.authSignInSubtitle,
                  textAlign: TextAlign.center,
                  style: context.secondaryText,
                ),
                const SizedBox(height: SnaparaSpace.xl),
                if (widget.registerMode) ...[
                  ..._buildRegisterFields(context, s, working),
                ] else ...[
                  _buildSignInCard(context, s, auth, working),
                ],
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
                  label: widget.registerMode
                      ? s.authCreateAccountButton
                      : s.authSignInButton,
                  onPressed: working ? null : _submit,
                ),
                const SizedBox(height: SnaparaSpace.lg),
                _AuthOrDivider(s.authOrDivider),
                const SizedBox(height: SnaparaSpace.lg),
                _AuthProviderButton(
                  label: s.authSignInWithApple,
                  leading: _appleIcon(context),
                  onPressed: working ? null : auth.signInWithApple,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                _AuthProviderButton(
                  label: s.showcaseGoogle,
                  leading: _googleIcon(context),
                  onPressed: working ? null : auth.signInWithGoogle,
                ),
                const SizedBox(height: SnaparaSpace.lg),
                _AuthEncryptionCard(
                  widget.registerMode
                      ? s.authCreateAccountEncryptionNote
                      : s.authSignInEncryptionNote,
                ),
                const SizedBox(height: SnaparaSpace.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  children: [
                    Text(
                      widget.registerMode
                          ? s.authHaveAccountPrompt
                          : s.authNoAccountPrompt,
                      style: context.secondaryText,
                    ),
                    _AuthInlineLinkButton(
                      label: widget.registerMode
                          ? s.authSignInButton
                          : s.authCreateAccountButton,
                      color: context.accentInk,
                      onTap: working
                          ? null
                          : () {
                              if (widget.registerMode) {
                                _returnToSignIn(context, auth);
                              } else {
                                auth.clearNotice();
                                context.push('/register');
                              }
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

  Widget _buildSignInCard(
    BuildContext context,
    AppLocalizations s,
    AuthenticationController auth,
    bool working,
  ) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLow,
      borderRadius: SnaparaShape.surface,
      border: Border.all(
        color: context.palette.outlineVariant.withValues(alpha: 0.65),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        SnaparaSpace.lg,
        SnaparaSpace.lg,
        SnaparaSpace.lg,
        SnaparaSpace.sm,
      ),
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
            action: TextInputAction.next,
            validator: (input) => _emailPattern.hasMatch(input?.trim() ?? '')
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
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _AuthInlineLinkButton(
              label: s.authForgotPasswordLink,
              color: context.accentInk,
              onTap: working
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

  List<Widget> _buildRegisterFields(
    BuildContext context,
    AppLocalizations s,
    bool working,
  ) => [
    SnaparaField(
      label: s.authDisplayNameLabel,
      externalLabel: true,
      hintText: s.authDisplayNameHint,
      controller: _displayName,
      textCapitalization: TextCapitalization.words,
      autofillHints: const [AutofillHints.name],
      action: TextInputAction.next,
      validator: (input) =>
          (input ?? '').trim().isEmpty ? s.authDisplayNameRequired : null,
    ),
    const SizedBox(height: SnaparaSpace.md),
    SnaparaField(
      label: s.authEmailAddressLabel,
      externalLabel: true,
      hintText: s.authEmailPlaceholder,
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      action: TextInputAction.next,
      validator: (input) => _emailPattern.hasMatch(input?.trim() ?? '')
          ? null
          : s.authEmailRequired,
    ),
    const SizedBox(height: SnaparaSpace.md),
    SnaparaField(
      label: s.authPassword,
      externalLabel: true,
      hintText: '••••••••••••',
      controller: _password,
      autofillHints: const [AutofillHints.newPassword],
      action: TextInputAction.next,
      obscure: _hidePassword,
      validator: (input) {
        final value = input ?? '';
        if (value.isEmpty) return s.authPasswordRequired;
        if (value.length < 6) return s.authWeakPassword;
        return null;
      },
      suffix: SnaparaIconButton(
        label: _hidePassword ? s.showcaseShowPassword : s.showcaseHidePassword,
        icon: _hidePassword
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        onPressed: () => setState(() => _hidePassword = !_hidePassword),
      ),
    ),
    const SizedBox(height: SnaparaSpace.md),
    SnaparaField(
      label: s.authConfirmPasswordLabel,
      externalLabel: true,
      hintText: '••••••••••••',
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
        onPressed: () =>
            setState(() => _hideConfirmPassword = !_hideConfirmPassword),
      ),
    ),
    const SizedBox(height: SnaparaSpace.sm),
    FormField<bool>(
      initialValue: _acceptedTerms,
      validator: (accepted) => accepted == true ? null : s.authTermsRequired,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: _acceptedTerms,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                activeColor: context.palette.primary,
                checkColor: context.palette.onPrimary,
                side: BorderSide(color: context.accentInk, width: 1.5),
                onChanged: working
                    ? null
                    : (value) {
                        final next = value ?? false;
                        setState(() => _acceptedTerms = next);
                        field.didChange(next);
                      },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SnaparaSpace.xs,
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: context.secondaryText,
                      children: [
                        TextSpan(text: s.authAgreePrefix),
                        TextSpan(
                          text: s.authTermsOfService,
                          style: context.secondaryText.copyWith(
                            color: context.accentInk,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: _termsTap,
                        ),
                        TextSpan(text: s.authAgreeAnd),
                        TextSpan(
                          text: s.authPrivacyPolicy,
                          style: context.secondaryText.copyWith(
                            color: context.accentInk,
                            fontWeight: FontWeight.w600,
                          ),
                          recognizer: _privacyTap,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: SnaparaSpace.minTarget,
                top: SnaparaSpace.xs,
              ),
              child: Text(
                field.errorText!,
                style: context.secondaryText.copyWith(
                  color: context.palette.error,
                  fontSize: 12.5,
                ),
              ),
            ),
        ],
      ),
    ),
  ];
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
                  title: s.authPasswordRecoveryTitle,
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
                const _AuthBrandHeader(stacked: true, markSize: 54),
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
                SnaparaField(
                  label: s.authEmailAddressLabel,
                  externalLabel: true,
                  hintText: s.authEmailPlaceholder,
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
                  label: s.authSendResetLink,
                  onPressed: working ? null : _submit,
                ),
                const SizedBox(height: SnaparaSpace.lg),
                _AuthEncryptionCard(s.authResetSecurityNote),
                const SizedBox(height: SnaparaSpace.xxl),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: SnaparaSpace.xs,
                  runSpacing: SnaparaSpace.xs,
                  children: [
                    Text(s.authBackToPrefix, style: context.secondaryText),
                    _AuthInlineLinkButton(
                      label: s.authSignInButton,
                      color: context.palette.onSurface,
                      underlined: true,
                      onTap: working
                          ? null
                          : () => _returnToSignIn(context, auth),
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
