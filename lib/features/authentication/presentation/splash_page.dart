import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Screen 01 — Splash Screen.
/// Centered official Snapara logo + tagline with a minimal loading state.
/// Auto-routes via GoRouter once session verification settles.
class AuthSplashPage extends StatelessWidget {
  const AuthSplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.gutter,
              vertical: SnaparaSpace.xl,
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SnaparaBrandMark(size: 88),
                    const SizedBox(height: SnaparaSpace.xl),
                    Text(
                      s.showcaseBrand,
                      textAlign: TextAlign.center,
                      style: context.displayTitle.copyWith(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.9,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.showcaseWelcomeTitle,
                      textAlign: TextAlign.center,
                      style: context.secondaryText.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: SnaparaSpace.xxl + SnaparaSpace.sm),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        value: disableAnimations ? 0.7 : null,
                        strokeWidth: 2.2,
                        color: palette.onSurfaceVariant,
                        backgroundColor: palette.outlineVariant.withValues(
                          alpha: 0.25,
                        ),
                        semanticsLabel: s.authChecking,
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
