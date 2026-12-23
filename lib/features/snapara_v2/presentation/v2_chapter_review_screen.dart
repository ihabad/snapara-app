import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 29 — Snapara 2.0 Chapter Review.
///
/// Completed chapter evidence review (`Sleep Routine`), summary banner
/// (`Supported by available evidence`), `Evidence` card, `Sealed protocol`
/// card, explicit causation caveat (`This does not prove causation.`),
/// `View evidence` / `Create film` actions, and confirmed 5-tab bottom shell.
class V2ChapterReviewScreen extends StatelessWidget {
  const V2ChapterReviewScreen({super.key});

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SnaparaV2Space.gutter,
                    SnaparaV2Space.sm,
                    SnaparaV2Space.gutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      SnaparaV2CircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.chaptersHome);
                          }
                        },
                      ),
                      const Spacer(),
                      const SnaparaBrandMark(size: 14),
                      const SizedBox(width: 5),
                      Text(
                        s.appTitle.toUpperCase(),
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.sm,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: SnaparaV2Colors.surfaceElevated,
                              borderRadius: SnaparaV2Radius.pill,
                              border: Border.all(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              child: Text(
                                s.v2ReviewCompletedBadge,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.limeSoft,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.v2TimelineChapterSleepRoutine,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2ReviewSleepQuestion,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderColor: SnaparaV2Colors.lime.withValues(
                            alpha: 0.45,
                          ),
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: SnaparaV2Colors.lime,
                                size: 22,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.v2ChaptersSupportedByEvidence,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.v2ReviewBasedOnRecorded,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ReviewEvidenceTitle,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2ReviewFiveFindings,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              _KvRow(
                                label: s.v2MirrorRecordedStatus,
                                value: s.v2ReviewRecordedNights,
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _KvRow(
                                label: s.v2ReviewCalculatedAverage,
                                value: '7h 12m',
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _KvRow(
                                label: s.v2ReviewObservedLaterSleep,
                                value: s.v2ReviewTrainingDays,
                                accentValue: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ReviewSealedProtocol,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2ReviewSavedBadge,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.limeSoft,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              _KvRow(
                                label: s.v2ReviewDurationLabel,
                                value: '8 weeks',
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _KvRow(
                                label: s.v2ReviewSourcesLabel,
                                value: s.v2ReviewAppleHealthAndNotes,
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _KvRow(
                                label: s.v2ReviewMeaningfulDifference,
                                value: s.v2ReviewThirtyMinutes,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 13,
                              color: SnaparaV2Colors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.v2ReviewCausationCaveat,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: OutlinedButton(
                                  onPressed: () => context.go(
                                    SnaparaV2Routes.weeklyReflection,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        SnaparaV2Colors.surfaceElevated,
                                    foregroundColor:
                                        SnaparaV2Colors.textPrimary,
                                    side: const BorderSide(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                  ),
                                  child: Text(
                                    s.v2ActiveChapterViewEvidence,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: SnaparaV2PrimaryButton(
                                label: s.v2MirrorCreateFilmAction,
                                icon: Icons.movie_creation_outlined,
                                onPressed: () =>
                                    context.go(SnaparaV2Routes.milestones),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const _Part08BottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  const _KvRow({
    required this.label,
    required this.value,
    this.accentValue = false,
  });

  final String label;
  final String value;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: accentValue
                ? SnaparaV2Colors.limeSoft
                : SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Part08BottomNav extends StatelessWidget {
  const _Part08BottomNav();

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: SnaparaV2Colors.obsidian,
        border: Border(top: BorderSide(color: SnaparaV2Colors.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: SnaparaV2Space.sm,
        horizontal: SnaparaV2Space.xs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final tab in SnaparaV2Tab.values)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  tab.icon,
                  size: 20,
                  color: tab == SnaparaV2Tab.chapters
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.chapters
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.chapters
                        ? SnaparaV2Colors.lime
                        : SnaparaV2Colors.textMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
