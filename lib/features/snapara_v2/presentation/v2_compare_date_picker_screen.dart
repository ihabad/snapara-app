import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 18 — Snapara 2.0 Compare Date Picker.
///
/// Back chevron (`<`), `Choose comparison`, dual date selectors (`A Jan 2024`
/// and `B Dec 2026`), compact month calendar, `Quality preview` rows, lime
/// `Compare photos` CTA, `Find best match`, and confirmed 5-tab bottom shell.
class V2CompareDatePickerScreen extends StatefulWidget {
  const V2CompareDatePickerScreen({
    this.onCompare,
    super.key,
  });

  final VoidCallback? onCompare;

  @override
  State<V2CompareDatePickerScreen> createState() =>
      _V2CompareDatePickerScreenState();
}

class _V2CompareDatePickerScreenState extends State<V2CompareDatePickerScreen> {
  int _selectedDay = 23;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final previews = [
      (s.v2ReviewQualityFraming, s.v2ReviewQualitySimilar),
      (s.v2ReviewQualityLighting, s.v2ReviewQualitySimilar),
      (s.v2ReviewQualityPose, s.v2ReviewQualitySimilar),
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
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SnaparaV2CircleIconButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(SnaparaV2Routes.mirrorHome);
                        }
                      },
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
                          s.v2ComparePickerTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2ComparePickerSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            const Expanded(
                              child: _CompareSlotCard(
                                tag: 'A',
                                monthLabel: 'Jan 2024',
                                dateLabel: '12 Jan 2024',
                                highlighted: false,
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _CompareSlotCard(
                                tag: 'B',
                                monthLabel: 'Dec 2026',
                                dateLabel: '$_selectedDay Dec 2026',
                                highlighted: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Dec 2026',
                                style: TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final day in [
                                    14,
                                    16,
                                    18,
                                    20,
                                    22,
                                    23,
                                    27,
                                    30,
                                  ])
                                    GestureDetector(
                                      onTap: () =>
                                          setState(() => _selectedDay = day),
                                      child: Container(
                                        width: 34,
                                        height: 30,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: day == _selectedDay
                                              ? SnaparaV2Colors.lime
                                              : SnaparaV2Colors.surfaceElevated,
                                          borderRadius: SnaparaV2Radius.pill,
                                        ),
                                        child: Text(
                                          '$day',
                                          style: TextStyle(
                                            color: day == _selectedDay
                                                ? SnaparaV2Colors.onLime
                                                : SnaparaV2Colors.textPrimary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.v2CompareQualityPreview,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.v2CompareHighMatch,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.limeSoft,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: SnaparaV2Space.sm),
                              for (var i = 0; i < previews.length; i++) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          previews[i].$1,
                                          style: const TextStyle(
                                            color:
                                                SnaparaV2Colors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        previews[i].$2,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 14,
                                        color: SnaparaV2Colors.limeSoft,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ComparePhotosAction,
                          onPressed:
                              widget.onCompare ??
                              () => context.go(
                                SnaparaV2Routes.compareNoiseFloor,
                              ),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => setState(() => _selectedDay = 23),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.limeSoft,
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(s.v2CompareFindBestMatch),
                        ),
                      ],
                    ),
                  ),
                ),
                _Part05BottomNav(activeTab: SnaparaV2Tab.mirror),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompareSlotCard extends StatelessWidget {
  const _CompareSlotCard({
    required this.tag,
    required this.monthLabel,
    required this.dateLabel,
    required this.highlighted,
  });

  final String tag;
  final String monthLabel;
  final String dateLabel;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: SnaparaV2Colors.surface,
        borderRadius: SnaparaV2Radius.control,
        border: Border.all(
          color: highlighted ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: highlighted
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.surfaceElevated,
                  borderRadius: SnaparaV2Radius.pill,
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    color: highlighted
                        ? SnaparaV2Colors.onLime
                        : SnaparaV2Colors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                monthLabel,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const SnaparaV2TimelineHero(height: 66),
          const SizedBox(height: 6),
          Text(
            dateLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _Part05BottomNav extends StatelessWidget {
  const _Part05BottomNav({required this.activeTab});

  final SnaparaV2Tab activeTab;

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
                  color: tab == activeTab
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == activeTab
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == activeTab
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
