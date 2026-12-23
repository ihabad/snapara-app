import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 02 — Snapara 2.0 Welcome.
///
/// Product promise and first account decision: top logo/wordmark header,
/// 5-figure silhouette/timeline hero frame, bold headline, 3 compact feature
/// rows, full-width lime `Begin` CTA, `I already have an account` link, and
/// 3-dot page indicator.
class V2WelcomeScreen extends StatelessWidget {
  const V2WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final features = [
      (Icons.person_search_outlined, s.v2WelcomeFeatureArchive),
      (Icons.history_rounded, s.v2WelcomeFeatureMirror),
      (Icons.movie_creation_outlined, s.v2WelcomeFeatureFilms),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.xs),
          Row(
            children: [
              const SnaparaBrandMark(size: 18),
              const SizedBox(width: SnaparaV2Space.sm),
              Text(
                s.appTitle.toUpperCase(),
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 3.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          const SnaparaV2TimelineHero(height: 204),
          const SizedBox(height: SnaparaV2Space.xl),
          Text(
            s.v2WelcomeHeadline,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 28,
              height: 1.12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          for (var i = 0; i < features.length; i++) ...[
            _WelcomeFeatureRow(
              icon: features[i].$1,
              label: features[i].$2,
              onTap: () => context.go(SnaparaV2Routes.demoTour),
            ),
            if (i < features.length - 1)
              const SizedBox(height: SnaparaV2Space.sm),
          ],
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2WelcomeGetStarted,
            pill: true,
            onPressed: () => context.go(SnaparaV2Routes.createAccount),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => context.go('/sign-in'),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2WelcomeSignInAction),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          const SnaparaV2PageDots(count: 3, activeIndex: 0),
        ],
      ),
    );
  }
}

class _WelcomeFeatureRow extends StatelessWidget {
  const _WelcomeFeatureRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SnaparaV2Colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: SnaparaV2Radius.control,
        side: BorderSide(color: SnaparaV2Colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaV2Space.md + 2,
            vertical: SnaparaV2Space.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: SnaparaV2Colors.limeSoft),
              const SizedBox(width: SnaparaV2Space.md),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: SnaparaV2Colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
