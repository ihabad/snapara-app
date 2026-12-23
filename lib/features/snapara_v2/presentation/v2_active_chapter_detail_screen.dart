import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 28 — Snapara 2.0 Active Chapter Detail.
///
/// Header `<` + `Active chapter` badge, `Consistency Chapter`, question,
/// `Week 5 of 8` · `62%` progress bar, metrics rows (`Sessions recorded: 14`,
/// `Captures: 8 of 16 planned`, `Next capture: Fri`), week timeline strip
/// (`W1`–`W8`), `Protocol sealed` row (`Original question and schedule
/// preserved`), `Capture now`, `View evidence`, `Pause chapter`, and confirmed
/// 5-tab bottom shell with `Chapters` active.
class V2ActiveChapterDetailScreen extends StatefulWidget {
  const V2ActiveChapterDetailScreen({super.key});

  @override
  State<V2ActiveChapterDetailScreen> createState() =>
      _V2ActiveChapterDetailScreenState();
}

class _V2ActiveChapterDetailScreenState
    extends State<V2ActiveChapterDetailScreen> {
  bool _paused = false;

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
                      const SizedBox(width: SnaparaV2Space.md),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            _paused
                                ? s.v2ChaptersPausedLabel
                                : s.v2ActiveChapterBadge,
                            style: TextStyle(
                              color: _paused
                                  ? SnaparaV2Colors.textMuted
                                  : SnaparaV2Colors.limeSoft,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
                        Text(
                          s.v2ArchiveSearchConsistencyChapter,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2ChaptersConsistencyQuestion,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2ActiveChapterWeekProgress,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    '62%',
                                    style: TextStyle(
                                      color: SnaparaV2Colors.limeSoft,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: SnaparaV2Radius.pill,
                                child: const LinearProgressIndicator(
                                  value: 0.62,
                                  minHeight: 4,
                                  backgroundColor:
                                      SnaparaV2Colors.surfaceElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    SnaparaV2Colors.lime,
                                  ),
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.md),
                              _DetailRow(
                                label: s.v2ActiveChapterSessionsRecorded,
                                value: '14',
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _DetailRow(
                                label: s.v2ActiveChapterCapturesLabel,
                                value: s.v2ActiveChapterCapturesValue,
                              ),
                              const Divider(
                                height: 14,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _DetailRow(
                                label: s.v2ChaptersNextCaptureFri,
                                value: '',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                s.v2TimelineTitle,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  for (var w = 1; w <= 8; w++)
                                    Column(
                                      children: [
                                        Icon(
                                          w <= 5
                                              ? Icons.check_circle_rounded
                                              : Icons
                                                    .radio_button_unchecked_rounded,
                                          size: 16,
                                          color: w <= 5
                                              ? SnaparaV2Colors.lime
                                              : SnaparaV2Colors.textMuted,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'W$w',
                                          style: TextStyle(
                                            color: w <= 5
                                                ? SnaparaV2Colors.textPrimary
                                                : SnaparaV2Colors.textMuted,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: SnaparaV2Colors.limeSoft,
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.v2ActiveChapterProtocolSealed,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.v2ActiveChapterProtocolNote,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ActiveChapterCaptureNow,
                          icon: Icons.camera_alt_outlined,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.smartCapture),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: () =>
                                context.go(SnaparaV2Routes.compareNoiseFloor),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: SnaparaV2Colors.surfaceElevated,
                              foregroundColor: SnaparaV2Colors.textPrimary,
                              side: const BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: SnaparaV2Radius.control,
                              ),
                            ),
                            child: Text(
                              s.v2ActiveChapterViewEvidence,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => setState(() => _paused = !_paused),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(
                            _paused
                                ? s.v2ChaptersResumeAction
                                : s.v2ActiveChapterPauseAction,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _ActiveChapterBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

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
        if (value.isNotEmpty)
          Text(
            value,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _ActiveChapterBottomNav extends StatelessWidget {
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
