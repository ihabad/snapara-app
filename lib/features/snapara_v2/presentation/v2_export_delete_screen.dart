import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 57 — Snapara 2.0 Export and Delete.
///
/// Header `<`, `Your data` + `Export or delete anytime.`, export card with
/// checked rows (`Original photos`, `Records and chapters`, `Films and
/// reports`, `Proof Seal information`), lime `Prepare export`, destructive
/// `Delete account` card, and `Learn what deletion includes >`.
class V2ExportDeleteScreen extends StatelessWidget {
  const V2ExportDeleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final included = [
      s.v2MeOriginalPhotos,
      s.v2DataRecordsChapters,
      s.v2DataFilmsReports,
      s.v2ReportExportProofSealInfo,
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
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
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(SnaparaV2Routes.privacySettings);
              }
            },
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2DataTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            s.v2PrivacyIntroRow4,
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
                  s.v2SettingsExportArchive,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  s.v2DataExportFullCopy,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.md),
                for (var i = 0; i < included.length; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          included[i],
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: SnaparaV2Colors.limeSoft,
                      ),
                    ],
                  ),
                  if (i < included.length - 1)
                    const Divider(height: 14, color: SnaparaV2Colors.hairline),
                ],
                const SizedBox(height: SnaparaV2Space.md),
                SnaparaV2PrimaryButton(
                  label: s.v2DataPrepareExport,
                  icon: Icons.download_outlined,
                  onPressed: () {},
                ),
                const SizedBox(height: SnaparaV2Space.sm),
                Text(
                  s.v2DataExportReadyNotice,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.error.withValues(alpha: 0.08),
            borderColor: SnaparaV2Colors.error.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.v2SettingsDeleteAccount,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.v2DataDeleteWarning,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.md),
                SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    onPressed: () =>
                        context.go(SnaparaV2Routes.deleteAccountConfirm),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SnaparaV2Colors.error,
                      side: BorderSide(
                        color: SnaparaV2Colors.error.withValues(alpha: 0.45),
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: SnaparaV2Radius.control,
                      ),
                    ),
                    child: Text(
                      s.v2SettingsDeleteAccount,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.xs),
                TextButton(
                  onPressed: () =>
                      context.go(SnaparaV2Routes.deleteAccountConfirm),
                  style: TextButton.styleFrom(
                    foregroundColor: SnaparaV2Colors.textSecondary,
                    textStyle: const TextStyle(fontSize: 11),
                  ),
                  child: Text('${s.v2DataLearnDeletion} >'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
