import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 35 — Snapara 2.0 Evidence Answer.
///
/// Header `<`, `SNAPARA` mark, count pill (`17`), question chip, `ANSWER`
/// headline (`Mar to May 2026.`), lime `WEEKLY SESSIONS` bar chart, explicitly
/// labeled evidence rows (`Recorded`, `Calculated`, `Observed`, `Interpreted`),
/// `FOLLOW UP` chips + input, and confirmed 5-tab bottom shell.
class V2EvidenceAnswerScreen extends StatelessWidget {
  const V2EvidenceAnswerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final evidenceRows = [
      (s.v2MirrorRecordedStatus, s.v2AnswerRow1Value, SnaparaV2Colors.lime),
      (
        s.v2IntelLabelCalculated,
        s.v2AnswerRow2Value,
        const Color(0xFF60A5FA),
      ),
      (s.v2IntelLabelObserved, s.v2AnswerRow3Value, const Color(0xFFA78BFA)),
      (
        s.v2IntelLabelInterpreted,
        s.v2AnswerRow4Value,
        const Color(0xFFFBBF24),
      ),
    ];
    const barHeights = [0.45, 0.55, 0.65, 0.72, 0.85, 0.92, 1.0, 0.96, 0.88];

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
                            context.go(SnaparaV2Routes.intelligenceHome);
                          }
                        },
                      ),
                      const Spacer(),
                      Text(
                        s.appTitle.toUpperCase(),
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Text(
                            '17',
                            style: TextStyle(
                              color: SnaparaV2Colors.textPrimary,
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
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: SnaparaV2Space.sm,
                          ),
                          child: Text(
                            s.v2IntelSuggest2,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2AnswerBadge,
                          style: const TextStyle(
                            color: SnaparaV2Colors.limeSoft,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.v2AnswerHeadline,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2AnswerSubheadline,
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
                              Text(
                                s.v2AnswerWeeklySessions,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: SnaparaV2Space.md),
                              SizedBox(
                                height: 76,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (var i = 0; i < barHeights.length; i++)
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                          ),
                                          child: FractionallySizedBox(
                                            heightFactor: barHeights[i],
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: i >= 4
                                                    ? SnaparaV2Colors.lime
                                                    : SnaparaV2Colors
                                                          .surfaceElevated,
                                                borderRadius:
                                                    const BorderRadius.vertical(
                                                      top: Radius.circular(4),
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        for (final row in evidenceRows) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SnaparaV2Space.md,
                              vertical: SnaparaV2Space.sm + 2,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  row.$1.toUpperCase(),
                                  style: TextStyle(
                                    color: row.$3,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  row.$2,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2AnswerFollowUpHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final chip in [
                              s.v2AnswerFollowUp1,
                              s.v2AnswerFollowUp2,
                              s.v2VoiceChipCreateReport,
                            ])
                              GestureDetector(
                                onTap: () => context.go(
                                  SnaparaV2Routes.insufficientEvidence,
                                ),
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
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      chip,
                                      style: const TextStyle(
                                        color: SnaparaV2Colors.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                _AnswerBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.intelligence
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.intelligence
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.intelligence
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
