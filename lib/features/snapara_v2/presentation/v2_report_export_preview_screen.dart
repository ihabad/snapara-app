import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 39 — Snapara 2.0 Report Export Preview.
///
/// Header `< Export report` + `4 pages`, document preview card (`Sleep Routine
/// Report`, `Page 1 of 4`), format selector (`PDF`, `CSV`, `Images`),
/// inclusion toggles (`Selected photos`, `Personal notes`, `Proof Seal
/// information`), opt-in `Review before sharing` toggle, lime `Export report`,
/// `Share instead`, and confirmed 5-tab bottom shell.
class V2ReportExportPreviewScreen extends StatefulWidget {
  const V2ReportExportPreviewScreen({super.key});

  @override
  State<V2ReportExportPreviewScreen> createState() =>
      _V2ReportExportPreviewScreenState();
}

class _V2ReportExportPreviewScreenState
    extends State<V2ReportExportPreviewScreen> {
  int _selectedFormat = 0; // 0: PDF, 1: CSV, 2: Images
  bool _selectedPhotos = true;
  bool _personalNotes = false;
  bool _proofSealInfo = true;
  bool _reviewBeforeSharing = true;

  static const _formats = ['PDF', 'CSV', 'Images'];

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
                            context.go(SnaparaV2Routes.reportDetail);
                          }
                        },
                      ),
                      const SizedBox(width: SnaparaV2Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.v2ReportDetailExportAction,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${s.v2TimelineChapterSleepRoutine}, ${s.v2MirrorDemoArchiveBadge}',
                              style: const TextStyle(
                                color: SnaparaV2Colors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: SnaparaV2Colors.surfaceElevated,
                          borderRadius: SnaparaV2Radius.pill,
                          border: Border.all(color: SnaparaV2Colors.hairline),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            s.v2ReportExportPagesBadge,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textSecondary,
                              fontSize: 10,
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
                      SnaparaV2Space.md,
                      SnaparaV2Space.gutter,
                      SnaparaV2Space.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: SnaparaV2Radius.control,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.v2ReportExportDocTitle,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  color: SnaparaV2Colors.lime.withValues(
                                    alpha: 0.28,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.v2ChaptersSupportedByEvidence,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.v2ReportExportPageOf,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2ReportExportFormatHeader,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            for (var i = 0; i < _formats.length; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedFormat = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == _selectedFormat
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.surfaceElevated,
                                      borderRadius: SnaparaV2Radius.control,
                                      border: Border.all(
                                        color: i == _selectedFormat
                                            ? SnaparaV2Colors.lime
                                            : SnaparaV2Colors.hairline,
                                      ),
                                    ),
                                    child: Text(
                                      _formats[i],
                                      style: TextStyle(
                                        color: i == _selectedFormat
                                            ? SnaparaV2Colors.onLime
                                            : SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < _formats.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              _ExportSwitchRow(
                                label: s.v2ReportExportSelectedPhotos,
                                value: _selectedPhotos,
                                onChanged: (v) =>
                                    setState(() => _selectedPhotos = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _ExportSwitchRow(
                                label: s.v2ReportBuilderPersonalNotes,
                                value: _personalNotes,
                                onChanged: (v) =>
                                    setState(() => _personalNotes = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _ExportSwitchRow(
                                label: s.v2ReportExportProofSealInfo,
                                value: _proofSealInfo,
                                onChanged: (v) =>
                                    setState(() => _proofSealInfo = v),
                              ),
                              const Divider(
                                height: 1,
                                color: SnaparaV2Colors.hairline,
                              ),
                              _ExportSwitchRow(
                                label: s.v2ReportExportReviewBeforeSharing,
                                value: _reviewBeforeSharing,
                                onChanged: (v) =>
                                    setState(() => _reviewBeforeSharing = v),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2ReportDetailExportAction,
                          onPressed: () =>
                              context.go(SnaparaV2Routes.professionalSharing),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () =>
                              context.go(SnaparaV2Routes.professionalSharing),
                          style: TextButton.styleFrom(
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: Text(s.v2ReportExportShareInstead),
                        ),
                      ],
                    ),
                  ),
                ),
                _ExportBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportSwitchRow extends StatelessWidget {
  const _ExportSwitchRow({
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

class _ExportBottomNav extends StatelessWidget {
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
