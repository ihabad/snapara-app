import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 02 — Snapara 2.0 Welcome.
///
/// Entry hub routing to Age & Account Creation, the isolated Demo Archive Tour,
/// or existing Sign In.
class V2WelcomeScreen extends StatelessWidget {
  const V2WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.xl),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SnaparaV2Badge(label: s.v2WelcomePrivacyBadge, accent: true),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          Text(
            s.v2WelcomeHeadline,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 36,
              height: 1.1,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2WelcomeSubtitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 16,
              height: 1.45,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xl),
          SnaparaV2Card(
            color: SnaparaV2Colors.obsidian,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.v2WelcomeShellPreviewTitle,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.md),
                Wrap(
                  spacing: SnaparaV2Space.sm,
                  runSpacing: SnaparaV2Space.sm,
                  children: [
                    for (final tab in SnaparaV2Tab.values)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: SnaparaV2Space.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                tab.icon,
                                size: 15,
                                color: SnaparaV2Colors.limeSoft,
                              ),
                              const SizedBox(width: SnaparaV2Space.xs + 2),
                              Text(
                                tab.label(s),
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2WelcomeGetStarted,
            onPressed: () => context.go(SnaparaV2Routes.createAccount),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2SecondaryButton(
            label: s.v2WelcomeDemoTourAction,
            icon: Icons.play_circle_outline_rounded,
            onPressed: () => context.go(SnaparaV2Routes.demoTour),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          TextButton(
            onPressed: () => context.go('/sign-in'),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                SnaparaV2Space.minTarget,
                SnaparaV2Space.minTarget,
              ),
              foregroundColor: SnaparaV2Colors.textSecondary,
            ),
            child: Text(s.v2WelcomeSignInAction),
          ),
        ],
      ),
    );
  }
}
