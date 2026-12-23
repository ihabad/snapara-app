import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 37 — Snapara 2.0 Intelligence Report Builder.
///
/// Header `<`, `SNAPARA` / `INTELLIGENCE REPORT BUILDER`, `Build report` +
/// `Evidence first, interpretation labeled.`, question/date inputs, `Include`
/// toggles, `Evidence legend` chips, lime `Generate report` CTA, `Save draft`,
/// and confirmed 5-tab bottom shell.
class V2IntelligenceReportBuilderScreen extends StatefulWidget {
  const V2IntelligenceReportBuilderScreen({super.key});

  @override
  State<V2IntelligenceReportBuilderScreen> createState() =>
      _V2IntelligenceReportBuilderScreenState();
}

class _V2IntelligenceReportBuilderScreenState
    extends State<V2IntelligenceReportBuilderScreen> {
  final _questionController = TextEditingController(
    text: 'How consistent was my training this year?',
  );
  bool _photos = true;
  bool _fitness = true;
  bool _sleep = false;
  bool _notes = false;
  bool _limitations = true;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            s.appTitle.toUpperCase(),
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 10,
                              letterSpacing: 3,
                            ),
                          ),
                          Text(
                            s.v2ReportBuilderTag,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 8,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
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
                          s.v2ReportBuilderTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          s.v2ReportBuilderSubtitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2CreateChapterQuestionLabel,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _questionController,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                          ),
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: SnaparaV2Colors.surfaceElevated,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.hairline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: SnaparaV2Radius.control,
                              borderSide: BorderSide(
                                color: SnaparaV2Colors.lime,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _DatePill(
                                label: s.v2ReportBuilderFrom,
                                value: 'Jan 2026',
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: _DatePill(
                                label: s.v2ReportBuilderTo,
                                value: 'Dec 2026',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ReportBuilderInclude,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              _IncludeSwitchRow(
                                label: s.v2FilterPhotos,
                                value: _photos,
                                onChanged: (v) => setState(() => _photos = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeSwitchRow(
                                label: s.v2ReportBuilderFitnessRecords,
                                value: _fitness,
                                onChanged: (v) => setState(() => _fitness = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeSwitchRow(
                                label: s.v2ReportBuilderSleepRecords,
                                value: _sleep,
                                onChanged: (v) => setState(() => _sleep = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeSwitchRow(
                                label: s.v2ReportBuilderPersonalNotes,
                                value: _notes,
                                onChanged: (v) => setState(() => _notes = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _IncludeSwitchRow(
                                label: s.v2ReportBuilderLimitations,
                                value: _limitations,
                                onChanged: (v) =>
                                    setState(() => _limitations = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ReportBuilderEvidenceLegend,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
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
                                    horizontal: 8,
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
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ReportBuilderGenerateAction,
                          icon: Icons.auto_awesome_outlined,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.reportDetail),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () =>
                              context.go(SnaparaV2Routes.intelligenceHome),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2ReportBuilderSaveDraft),
                        ),
                      ],
                    ),
                  ),
                ),
                const _Part10BottomNav(activeTab: SnaparaV2Tab.intelligence),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SnaparaV2Card(
      color: SnaparaV2Colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncludeSwitchRow extends StatelessWidget {
  const _IncludeSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: SnaparaV2Colors.lime,
            activeThumbColor: SnaparaV2Colors.onLime,
            inactiveTrackColor: SnaparaV2Colors.surfaceElevated,
          ),
        ],
      ),
    );
  }
}

class _Part10BottomNav extends StatelessWidget {
  const _Part10BottomNav({required this.activeTab});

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
