import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 01 — Snapara 2.0 Splash.
///
/// Deep-black brand entry using the existing Snapara logo asset, tracked
/// `SNAPARA` wordmark, lime status dot and divider, short subtitle line, and
/// subtle bottom privacy line.
class V2SplashScreen extends StatelessWidget {
  const V2SplashScreen({
    this.onContinue,
    this.showContinueAction = false,
    super.key,
  });

  final VoidCallback? onContinue;
  final bool showContinueAction;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaV2Space.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaV2Space.xl,
                vertical: SnaparaV2Space.xl,
              ),
              child: Column(
                children: [
                  const Spacer(),
                  const SnaparaBrandMark(size: 32),
                  const SizedBox(height: SnaparaV2Space.md),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: SnaparaV2Colors.lime,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.lg),
                  Text(
                    s.appTitle.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 8,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Container(
                    width: 24,
                    height: 1.5,
                    color: SnaparaV2Colors.lime,
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Text(
                    s.v2SplashTagline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const Spacer(),
                  if (showContinueAction) ...[
                    SizedBox(
                      width: double.infinity,
                      child: SnaparaV2PrimaryButton(
                        label: s.v2WelcomeGetStarted,
                        pill: true,
                        onPressed:
                            onContinue ??
                            () => context.go(SnaparaV2Routes.welcome),
                      ),
                    ),
                    const SizedBox(height: SnaparaV2Space.lg),
                  ],
                  Text(
                    s.v2SplashVaultStatus,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 11,
                      letterSpacing: 0.2,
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
