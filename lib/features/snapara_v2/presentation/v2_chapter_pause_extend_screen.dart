import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 32 — Snapara 2.0 Chapter Pause and Extend.
///
/// Header `<`, `Adjust chapter`, `Consistency Chapter · Week 5 of 8`,
/// `Pause` / `Extend` toggle, pause duration options (`1 week`, `2 weeks`,
/// `Until I resume`), `Add weeks` stepper (`-` / `2` / `+` -> `New total: 10
/// weeks`), sealed-protocol amendment notice, `Save adjustment` CTA, `End
/// chapter early`, and confirmed 5-tab bottom shell.
class V2ChapterPauseExtendScreen extends StatefulWidget {
  const V2ChapterPauseExtendScreen({
    this.baseWeeks = 8,
    this.onSaveAdjustment,
    super.key,
  });

  final int baseWeeks;
  final VoidCallback? onSaveAdjustment;

  @override
  State<V2ChapterPauseExtendScreen> createState() =>
      _V2ChapterPauseExtendScreenState();
}

class _V2ChapterPauseExtendScreenState
    extends State<V2ChapterPauseExtendScreen> {
  bool _extendMode = false;
  int _pauseOption = 1; // 0: 1 week, 1: 2 weeks, 2: Until I resume
  int _addWeeks = 2;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.chaptersHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final pauseOptions = [
      s.v2AdjustOneWeek,
      s.v2AdjustTwoWeeks,
      s.v2AdjustUntilResume,
    ];
    final newTotal = widget.baseWeeks + _addWeeks;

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
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SnaparaV2CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () => _close(context),
                    ),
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
                          s.v2AdjustChapterTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${s.v2ArchiveSearchConsistencyChapter} · ${s.v2ActiveChapterWeekProgress}',
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: _ModeTabButton(
                                label: s.v2AdjustPauseTab,
                                active: !_extendMode,
                                onTap: () =>
                                    setState(() => _extendMode = false),
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _ModeTabButton(
                                label: s.v2AdjustExtendTab,
                                active: _extendMode,
                                onTap: () => setState(() => _extendMode = true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        for (var i = 0; i < pauseOptions.length; i++) ...[
                          Material(
                            color: i == _pauseOption
                                ? SnaparaV2Colors.surfaceElevated
                                : SnaparaV2Colors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: SnaparaV2Radius.control,
                              side: BorderSide(
                                color: i == _pauseOption
                                    ? SnaparaV2Colors.lime
                                    : SnaparaV2Colors.hairline,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => setState(() => _pauseOption = i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SnaparaV2Space.md,
                                  vertical: SnaparaV2Space.sm + 4,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      i == _pauseOption
                                          ? Icons.check_circle_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      size: 18,
                                      color: i == _pauseOption
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.textMuted,
                                    ),
                                    const SizedBox(width: SnaparaV2Space.md),
                                    Expanded(
                                      child: Text(
                                        pauseOptions[i],
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: SnaparaV2Space.xs + 2),
                        ],
                        const SizedBox(height: SnaparaV2Space.sm),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  s.v2AdjustAddWeeks,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    tooltip: 'Decrease weeks',
                                    onPressed: _addWeeks > 1
                                        ? () => setState(() => _addWeeks--)
                                        : null,
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          SnaparaV2Colors.surfaceElevated,
                                      foregroundColor:
                                          SnaparaV2Colors.textPrimary,
                                    ),
                                    icon: const Icon(
                                      Icons.remove_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SnaparaV2Space.xl,
                                    ),
                                    child: Text(
                                      '$_addWeeks',
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Increase weeks',
                                    onPressed: () =>
                                        setState(() => _addWeeks++),
                                    style: IconButton.styleFrom(
                                      backgroundColor: SnaparaV2Colors.lime,
                                      foregroundColor: SnaparaV2Colors.onLime,
                                    ),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.v2AdjustNewTotal(newTotal),
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textSecondary,
                                  fontSize: 11,
                                ),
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
                                child: Text(
                                  s.v2AdjustSealedAmendmentNotice,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textSecondary,
                                    fontSize: 11,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2AdjustSaveAction,
                          onPressed:
                              widget.onSaveAdjustment ?? () => _close(context),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => _close(context),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2AdjustEndEarlyAction),
                        ),
                      ],
                    ),
                  ),
                ),
                _AdjustBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? SnaparaV2Colors.lime
              : SnaparaV2Colors.surfaceElevated,
          borderRadius: SnaparaV2Radius.control,
          border: Border.all(
            color: active ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? SnaparaV2Colors.onLime
                : SnaparaV2Colors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AdjustBottomNav extends StatelessWidget {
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
