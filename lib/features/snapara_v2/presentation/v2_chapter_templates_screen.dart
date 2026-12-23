import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 26 — Snapara 2.0 Chapter Templates.
///
/// Header `< Chapter Templates`, `Start a chapter` + `Choose a question or
/// create your own.`, 4 template cards (`Consistency`, `Sleep Routine`,
/// `Strength Progress`, `Photo Journey`), `Create custom chapter` card, and
/// confirmed 5-tab bottom shell with `Chapters` active.
class V2ChapterTemplatesScreen extends StatelessWidget {
  const V2ChapterTemplatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final templates = [
      (
        icon: Icons.event_available_outlined,
        title: s.v2PersonalizationGoalConsistency,
        duration: '8 weeks',
      ),
      (
        icon: Icons.nightlight_outlined,
        title: s.v2TimelineChapterSleepRoutine,
        duration: '6 weeks',
      ),
      (
        icon: Icons.fitness_center_rounded,
        title: s.v2ChapterTemplateStrength,
        duration: '12 weeks',
      ),
      (
        icon: Icons.photo_library_outlined,
        title: s.v2ChapterTemplatePhotoJourney,
        duration: '48 weeks',
      ),
    ];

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
                      Text(
                        s.v2ChapterTemplatesTitle,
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
                          s.v2ChapterTemplatesHeadline,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2ChapterTemplatesSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        for (final item in templates) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: EdgeInsets.zero,
                            child: InkWell(
                              onTap: () => context.go(
                                SnaparaV2Routes.createCustomChapter,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  SnaparaV2Space.md,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 20,
                                      color: SnaparaV2Colors.limeSoft,
                                    ),
                                    const SizedBox(width: SnaparaV2Space.md),
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      item.duration,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: SnaparaV2Colors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.sm),
                        ],
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderColor: SnaparaV2Colors.lime.withValues(
                            alpha: 0.45,
                          ),
                          padding: EdgeInsets.zero,
                          child: InkWell(
                            onTap: () => context.go(
                              SnaparaV2Routes.createCustomChapter,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(SnaparaV2Space.md),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      color: SnaparaV2Colors.lime,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                      color: SnaparaV2Colors.onLime,
                                    ),
                                  ),
                                  const SizedBox(width: SnaparaV2Space.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.v2ChapterTemplateCustomTitle,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          s.v2ChapterTemplateCustomSubtitle,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: SnaparaV2Colors.limeSoft,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _TemplatesBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TemplatesBottomNav extends StatelessWidget {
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
