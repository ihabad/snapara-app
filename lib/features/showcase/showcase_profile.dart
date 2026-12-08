import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_fields.dart';
import '../../core/widgets/snapara_scaffold.dart';
import 'showcase_widgets.dart';

class WelcomePreview extends StatelessWidget {
  const WelcomePreview({
    required this.onSignIn,
    required this.onLanguage,
    super.key,
  });

  final VoidCallback onSignIn;
  final VoidCallback onLanguage;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final topSpace = (MediaQuery.sizeOf(context).height * .06).clamp(
      12.0,
      56.0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SnaparaAction(
            label: strings.showcaseLanguage,
            icon: Icons.language_rounded,
            kind: SnaparaActionStyle.plain,
            onPressed: onLanguage,
          ),
        ),
        SizedBox(height: topSpace),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: _BrandMark(size: 66),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        Text(strings.showcaseBrand, style: context.sectionTitle),
        const SizedBox(height: SnaparaSpace.md),
        SnaparaHeading(strings.showcaseWelcomeTitle, page: true),
        const SizedBox(height: SnaparaSpace.md),
        Text(strings.showcaseWelcomeBody, style: context.secondaryText),
        const SizedBox(height: SnaparaSpace.xxl),
        SnaparaAction(
          label: strings.authRegister,
          onPressed: context.showSampleFeedback,
        ),
        const SizedBox(height: SnaparaSpace.sm),
        SnaparaAction(
          label: strings.authSignIn,
          kind: SnaparaActionStyle.secondary,
          onPressed: onSignIn,
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaStatus(
          strings.showcaseLocalPrivacy,
          icon: Icons.lock_outline_rounded,
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Wrap(
          children: [
            SnaparaAction(
              label: strings.showcaseTerms,
              kind: SnaparaActionStyle.plain,
              onPressed: context.showSampleFeedback,
            ),
            SnaparaAction(
              label: strings.showcasePrivacy,
              kind: SnaparaActionStyle.plain,
              onPressed: context.showSampleFeedback,
            ),
          ],
        ),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/snapara-symbol-white.png',
    excludeFromSemantics: true,
    width: size,
    height: size,
    color: context.palette.primary,
    errorBuilder: (context, error, stack) => SizedBox.square(dimension: size),
  );
}

class SignInPreview extends StatefulWidget {
  const SignInPreview({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  State<SignInPreview> createState() => _SignInPreviewState();
}

class _SignInPreviewState extends State<SignInPreview> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _form.currentState!.reset();
    _email.clear();
    _password.clear();
    context.showSampleFeedback();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaTopBar(
            leading: BackButton(onPressed: widget.onBack),
            trailing: const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: _BrandMark(size: 28),
            ),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          PreviewTitle(strings.showcaseSignInTitle),
          const SizedBox(height: SnaparaSpace.sm),
          Text(strings.showcaseSignInBody, style: context.secondaryText),
          const SizedBox(height: SnaparaSpace.xl),
          _ProviderButton(
            label: strings.showcaseApple,
            asset: 'assets/showcase/providers/apple-white.png',
            onPressed: context.showSampleFeedback,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          _ProviderButton(
            label: strings.showcaseGoogle,
            asset: 'assets/showcase/providers/google-g.png',
            light: true,
            onPressed: context.showSampleFeedback,
          ),
          const SizedBox(height: SnaparaSpace.xl),
          Row(
            children: [
              const Expanded(child: SnaparaDivider()),
              const SizedBox(width: SnaparaSpace.sm),
              Flexible(
                flex: 3,
                child: Text(
                  strings.showcaseOrEmail,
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
            label: strings.showcaseDevelopmentEmail,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            action: TextInputAction.next,
            validator: (input) =>
                RegExp(
                  r'^[^\s@]+@[^\s@]+\.test$',
                  caseSensitive: false,
                ).hasMatch(input?.trim() ?? '')
                ? null
                : strings.showcaseSampleEmailRequired,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaField(
            label: strings.showcaseDevelopmentPassword,
            controller: _password,
            action: TextInputAction.done,
            obscure: _hidePassword,
            validator: (input) =>
                (input ?? '').isEmpty ? strings.authPasswordRequired : null,
            onSubmitted: (_) => _submit(context),
            suffix: SnaparaIconButton(
              label: _hidePassword
                  ? strings.showcaseShowPassword
                  : strings.showcaseHidePassword,
              icon: _hidePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
            ),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaAction(
            label: strings.authSignIn,
            onPressed: () => _submit(context),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          Align(
            child: SnaparaAction(
              label: strings.authResetPassword,
              kind: SnaparaActionStyle.plain,
              onPressed: context.showSampleFeedback,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.label,
    required this.asset,
    required this.onPressed,
    this.light = false,
  });

  final String label;
  final String asset;
  final bool light;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = light ? const Color(0xFF1F1F1F) : Colors.white;
    return Semantics(
      button: true,
      child: Material(
        color: light ? Colors.white : Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: SnaparaShape.control,
          side: BorderSide(
            color: light
                ? const Color(0xFF747775)
                : context.palette.onSurfaceVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          highlightColor: foreground.withValues(alpha: .12),
          focusColor: foreground.withValues(alpha: .18),
          splashFactory: NoSplash.splashFactory,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    asset,
                    width: light ? 18 : 24,
                    height: light ? 18 : 44,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stack) =>
                        const SizedBox(width: 18),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: context.readingText.copyWith(
                          color: foreground,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfilePreview extends StatelessWidget {
  const ProfilePreview({
    required this.onBack,
    required this.onLanguage,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onLanguage;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaTopBar(leading: BackButton(onPressed: onBack)),
        PreviewTitle(strings.showcaseProfile),
        const SizedBox(height: SnaparaSpace.xl),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: context.palette.surfaceContainer,
              foregroundColor: context.palette.onSurfaceVariant,
              child: const Icon(Icons.person_outline_rounded, size: 24),
            ),
            const SizedBox(width: SnaparaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SnaparaHeading(strings.showcaseSampleName),
                  Text(strings.showcaseFree, style: context.secondaryText),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.md),
        SnaparaStatus(
          strings.showcaseSampleVerified,
          icon: Icons.verified_outlined,
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaHeading(strings.showcasePreferences),
        const SizedBox(height: SnaparaSpace.sm),
        SnaparaGroup(
          rows: [
            SnaparaRow(
              icon: Icons.language_rounded,
              title: strings.showcaseAppearance,
              onTap: onLanguage,
            ),
            SnaparaRow(
              icon: Icons.notifications_none_rounded,
              title: strings.showcaseNotifications,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.favorite_border_rounded,
              title: strings.showcaseHealth,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.credit_card_outlined,
              title: strings.showcaseSubscription,
              onTap: context.showSampleFeedback,
            ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaHeading(strings.showcaseDataSettings),
        const SizedBox(height: SnaparaSpace.sm),
        SnaparaGroup(
          rows: [
            SnaparaRow(
              icon: Icons.lock_outline_rounded,
              title: strings.showcaseAppLock,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.folder_outlined,
              title: strings.showcaseBackup,
              onTap: context.showSampleFeedback,
            ),
            SnaparaRow(
              icon: Icons.help_outline_rounded,
              title: strings.showcaseHelp,
              onTap: context.showSampleFeedback,
            ),
          ],
        ),
      ],
    );
  }
}
