import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 33 — Snapara 2.0 Intelligence Home.
///
/// Header with `SNAPARA` logo/wordmark, `Intelligence` + `Answers from your
/// evidence.`, prompt card (`Ask your transformation.`), `SUGGESTED` question
/// rows, `EVIDENCE` legend chips (`Recorded`, `Calculated`, `Observed`,
/// `Interpreted`), bottom ask input with voice & send actions, and confirmed
/// 5-tab bottom shell with `Intelligence` active.
class V2IntelligenceHomeScreen extends StatefulWidget {
  const V2IntelligenceHomeScreen({super.key});

  @override
  State<V2IntelligenceHomeScreen> createState() =>
      _V2IntelligenceHomeScreenState();
}

class _V2IntelligenceHomeScreenState extends State<V2IntelligenceHomeScreen> {
  final _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final suggested = [
      (
        icon: Icons.bar_chart_rounded,
        label: s.v2IntelSuggest1,
        route: SnaparaV2Routes.evidenceAnswer,
      ),
      (
        icon: Icons.event_available_outlined,
        label: s.v2IntelSuggest2,
        route: SnaparaV2Routes.evidenceAnswer,
      ),
      (
        icon: Icons.photo_library_outlined,
        label: s.v2IntelSuggest3,
        route: SnaparaV2Routes.evidenceAnswer,
      ),
      (
        icon: Icons.help_outline_rounded,
        label: s.v2IntelSuggest4,
        route: SnaparaV2Routes.insufficientEvidence,
      ),
    ];
    final legend = [
      (s.v2MirrorRecordedStatus, SnaparaV2Colors.lime),
      (s.v2IntelLabelCalculated, const Color(0xFF60A5FA)),
      (s.v2IntelLabelObserved, const Color(0xFFA78BFA)),
      (s.v2IntelLabelInterpreted, const Color(0xFFFBBF24)),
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
                        Row(
                          children: [
                            const SnaparaBrandMark(size: 16),
                            const SizedBox(width: 6),
                            Text(
                              s.appTitle.toUpperCase(),
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 3,
                              ),
                            ),
                            const Spacer(),
                            SnaparaV2CircleIconButton(
                              icon: Icons.mic_none_rounded,
                              tooltip: s.v2VoiceTitle,
                              onPressed: () => context.go(
                                SnaparaV2Routes.voiceIntelligence,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        Text(
                          s.v2TabIntelligence,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                          ),
                        ),
                        Text(
                          s.v2IntelSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surfaceElevated,
                          padding: const EdgeInsets.all(SnaparaV2Space.lg),
                          child: InkWell(
                            onTap: () => context.go(
                              SnaparaV2Routes.voiceIntelligence,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: SnaparaV2Colors.lime,
                                  size: 20,
                                ),
                                const SizedBox(height: SnaparaV2Space.md),
                                Text(
                                  s.v2IntelAskCardTitle,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 20,
                                    height: 1.15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2IntelSuggestedHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        for (final item in suggested) ...[
                          SnaparaV2Card(
                            color: SnaparaV2Colors.surface,
                            padding: EdgeInsets.zero,
                            child: InkWell(
                              onTap: () => context.go(item.route),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: SnaparaV2Space.md,
                                  vertical: SnaparaV2Space.sm + 3,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 16,
                                      color: SnaparaV2Colors.limeSoft,
                                    ),
                                    const SizedBox(width: SnaparaV2Space.sm + 2),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textPrimary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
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
                          const SizedBox(height: 6),
                        ],
                        const SizedBox(height: SnaparaV2Space.sm),
                        Text(
                          s.v2IntelEvidenceHeader,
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
                            for (final item in legend)
                              DecoratedBox(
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
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: item.$2,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        item.$1,
                                        style: const TextStyle(
                                          color: SnaparaV2Colors.textSecondary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _queryController,
                                style: const TextStyle(
                                  color: SnaparaV2Colors.textPrimary,
                                  fontSize: 13,
                                ),
                                decoration: InputDecoration(
                                  hintText: s.v2IntelAskInputHint,
                                  hintStyle: const TextStyle(
                                    color: SnaparaV2Colors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: SnaparaV2Colors.surfaceElevated,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  enabledBorder: const OutlineInputBorder(
                                    borderRadius: SnaparaV2Radius.pill,
                                    borderSide: BorderSide(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                  ),
                                  focusedBorder: const OutlineInputBorder(
                                    borderRadius: SnaparaV2Radius.pill,
                                    borderSide: BorderSide(
                                      color: SnaparaV2Colors.lime,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: s.v2VoiceAskAction,
                              onPressed: () =>
                                  context.go(SnaparaV2Routes.evidenceAnswer),
                              style: IconButton.styleFrom(
                                backgroundColor: SnaparaV2Colors.lime,
                                foregroundColor: SnaparaV2Colors.onLime,
                              ),
                              icon: const Icon(
                                Icons.arrow_upward_rounded,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const _IntelBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IntelBottomNav extends StatelessWidget {
  const _IntelBottomNav();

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
