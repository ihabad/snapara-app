import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 01 — Snapara 2.0 Splash.
///
/// Minimalist obsidian splash view that surfaces local-first vault readiness
/// and provides a fail-closed handoff to Welcome when unauthenticated.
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
              padding: const EdgeInsets.all(SnaparaV2Space.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.obsidian,
                      borderRadius: SnaparaV2Radius.card,
                      border: Border.all(
                        color: SnaparaV2Colors.lime.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Icon(
                      Icons.lens_blur_rounded,
                      size: 36,
                      color: SnaparaV2Colors.lime,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.xl),
                  Text(
                    s.appTitle,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.sm),
                  Text(
                    s.v2SplashTagline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textSecondary,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.xl),
                  const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: SnaparaV2Colors.lime,
                    ),
                  ),
                  const SizedBox(height: SnaparaV2Space.md),
                  Text(
                    s.v2SplashVaultStatus,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  if (showContinueAction) ...[
                    const SizedBox(height: SnaparaV2Space.xl),
                    SizedBox(
                      width: double.infinity,
                      child: SnaparaV2PrimaryButton(
                        label: s.v2WelcomeGetStarted,
                        onPressed:
                            onContinue ??
                            () => context.go(SnaparaV2Routes.welcome),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
