import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 30 — Snapara 2.0 Weekly Reflection.
///
/// Header `< Weekly reflection`, `Week of 16 Dec.`, compact media preview +
/// weekly metrics, `What changed` card, `Your reflection` input, lime
/// `Save reflection` CTA, `Skip this week`, and confirmed 5-tab bottom shell.
class V2WeeklyReflectionScreen extends StatefulWidget {
  const V2WeeklyReflectionScreen({
    this.onSave,
    this.onSkip,
    super.key,
  });

  final ValueChanged<String>? onSave;
  final VoidCallback? onSkip;

  @override
  State<V2WeeklyReflectionScreen> createState() =>
      _V2WeeklyReflectionScreenState();
}

class _V2WeeklyReflectionScreenState extends State<V2WeeklyReflectionScreen> {
  final _reflectionController = TextEditingController();

  @override
  void dispose() {
    _reflectionController.dispose();
    super.dispose();
  }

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
                            context.go(SnaparaV2Routes.chapterReview);
                          }
                        },
                      ),
                      const SizedBox(width: SnaparaV2Space.md),
                      Text(
                        s.v2WeeklyReflectionTitle,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.v2WeeklyReflectionWeekOf,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 64,
                                height: 74,
                                child: SnaparaV2TimelineHero(height: 74),
                              ),
                              const SizedBox(width: SnaparaV2Space.md),
                              Expanded(
                                child: Column(
                                  children: [
                                    _MetricLine(
                                      label: s.v2ActiveChapterSessionsRecorded,
                                      value: '4',
                                    ),
                                    const SizedBox(height: 6),
                                    _MetricLine(
                                      label: s.v2WeeklySleepAverage,
                                      value: '7h 12m',
                                    ),
                                    const SizedBox(height: 6),
                                    _MetricLine(
                                      label: s.v2ActiveChapterCapturesLabel,
                                      value: s.v2WeeklyCapturesPlanned,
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 15,
                                    color: SnaparaV2Colors.limeSoft,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.v2WeeklyWhatChanged,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.v2WeeklyWhatChangedBody,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textSecondary,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2WeeklyYourReflection,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _reflectionController,
                          maxLines: 3,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: InputDecoration(
                            hintText: s.v2WeeklyReflectionHint,
                            hintStyle: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                            ),
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: const EdgeInsets.all(12),
                            enabledBorder: const OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.lime,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.lg),
                        SnaparaV2PrimaryButton(
                          label: s.v2WeeklySaveReflection,
                          onPressed: () {
                            if (widget.onSave != null) {
                              widget.onSave!(_reflectionController.text.trim());
                            } else {
                              context.go(SnaparaV2Routes.milestones);
                            }
                          },
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed:
                              widget.onSkip ??
                              () => context.go(SnaparaV2Routes.milestones),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2WeeklySkipThisWeek),
                        ),
                      ],
                    ),
                  ),
                ),
                _ReflectionBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({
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
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: SnaparaV2Colors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ReflectionBottomNav extends StatelessWidget {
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
