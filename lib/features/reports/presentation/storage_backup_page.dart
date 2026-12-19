import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../progress/domain/progress_records.dart';
import '../../progress/domain/unit_converter.dart';
import '../../progress/presentation/progress_controller.dart';
import '../../progress/presentation/progress_editors.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';
import '../../workspace/presentation/snapara_tab_dock.dart';
import 'account_deletion_helper.dart';
import 'vault_backup_controller.dart';

class StorageAndBackupPage extends StatefulWidget {
  const StorageAndBackupPage({
    required this.backup,
    required this.preferences,
    required this.journeys,
    required this.auth,
    required this.onVaultDataChanged,
    super.key,
  });

  final VaultBackupController backup;
  final PreferencesController preferences;
  final JourneyController journeys;
  final AuthenticationController auth;
  final VoidCallback onVaultDataChanged;

  @override
  State<StorageAndBackupPage> createState() => _StorageAndBackupPageState();
}

class _StorageAndBackupPageState extends State<StorageAndBackupPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(widget.backup.loadDiagnostics());
      }
    });
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Future<void> _clearTempExports() async {
    final s = AppLocalizations.of(context);
    await widget.backup.clearTemporaryExports();
    if (!mounted) return;
    if (widget.backup.error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.storageExportsClearedNotice)),
      );
    }
  }

  Future<void> _openCreateBackupSheet() async {
    final s = AppLocalizations.of(context);
    final recoveryKey = await showSnaparaSheet<String>(
      context,
      title: s.backupCreateAction,
      closeLabel: s.showcaseClose,
      builder: (_) => _CreateBackupSheet(
        backup: widget.backup,
        preferences: widget.preferences,
      ),
    );
    if (recoveryKey != null && mounted) {
      await _showRecoveryKeyOnceDialog(recoveryKey);
    }
  }

  Future<void> _showRecoveryKeyOnceDialog(String key) async {
    final s = AppLocalizations.of(context);
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(s.backupGenerateRecoveryKey),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.backupRecoveryKeyWarning),
            const SizedBox(height: SnaparaSpace.sm),
            SelectableText(key),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              unawaited(widget.backup.copyRecoveryKey(key));
            },
            child: Text(s.backupCopyRecoveryKeyAction),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.showcaseDone),
          ),
        ],
      ),
    );
  }

  Future<void> _openRestoreSheet() async {
    final s = AppLocalizations.of(context);
    final restored = await showSnaparaSheet<bool>(
      context,
      title: s.backupRestoreAction,
      closeLabel: s.showcaseClose,
      builder: (_) => _RestoreBackupSheet(backup: widget.backup),
    );
    if (restored == true && mounted) {
      widget.onVaultDataChanged();
    }
  }

  Future<void> _exportOriginalZip() async {
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: s.zipExportWarningTitle,
      confirm: s.zipExportAction,
      cancel: s.cancelAction,
    );
    if (!ok || !mounted) return;
    final receipt = await widget.backup.exportOriginalPhotosZip(
      suggestedFileName: 'snapara_originals.zip',
      journeyId: widget.journeys.activeJourney?.id,
    );
    if (receipt != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${s.zipExportAction} (${receipt.exportedCount})'),
        ),
      );
    }
  }

  Future<void> _eraseLocalVault() async {
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: s.eraseLocalVaultConfirm,
      confirm: s.eraseLocalVaultAction,
      cancel: s.cancelAction,
    );
    if (!ok || !mounted) return;
    final erased = await widget.backup.eraseLocalVault();
    if (erased && mounted) {
      widget.onVaultDataChanged();
    }
  }

  Future<void> _deleteAccount() => runAccountDeletionFlow(
    context,
    auth: widget.auth,
    backup: widget.backup,
    onVaultDataChanged: widget.onVaultDataChanged,
  );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.backup, widget.preferences]),
      builder: (context, _) {
        final diag = widget.backup.diagnostics;
        final lastBackup = widget.preferences.lastBackupAt;
        final hasDiagnosticsError = widget.backup.diagnosticsError != null;

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  BackButton(
                    onPressed: () {
                      if (context.canPop()) context.pop();
                    },
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.showcaseBackup,
                          textAlign: TextAlign.center,
                          style: context.sectionTitle,
                        ),
                        const SizedBox(height: SnaparaSpace.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaSpace.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 12,
                                color: context.palette.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  s.storageEncryptedPill,
                                  style: context.metadata,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: s.privacyTransparencyTitle,
                    icon: const Icon(Icons.shield_outlined, size: 20),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(SnaparaSpace.minTarget),
                    ),
                    onPressed: () => context.push('/profile/privacy'),
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.lg),
              if (widget.backup.loading && diag == null)
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                )
              else if (hasDiagnosticsError && diag == null)
                SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.storageDiagnosticsError,
                  action: SnaparaAction(
                    label: s.labRetry,
                    onPressed: widget.backup.loadDiagnostics,
                  ),
                )
              else if (diag != null) ...[
                if (hasDiagnosticsError) ...[
                  SnaparaSurface(
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: context.palette.error,
                          size: 20,
                        ),
                        const SizedBox(width: SnaparaSpace.sm),
                        Expanded(
                          child: Text(
                            s.storageDiagnosticsError,
                            style: context.secondaryText.copyWith(
                              color: context.palette.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                _StorageBreakdownCard(
                  title: s.storageBreakdownTitle,
                  originalsLabel: s.storageOriginalsShort,
                  thumbnailsLabel: s.storageThumbnailsCacheShort,
                  vaultDbLabel: s.storageVaultDbLabel,
                  tempExportsLabel: s.storageTempExportsLabel,
                  totalSummary:
                      '${s.storageVaultTotalLabel}: ${_formatBytes(diag.totalUsedBytes)} · ${s.storageAvailableLabel}: ${_formatBytes(diag.availableBytes)}',
                  clearTempLabel: s.clearTempShortAction,
                  originalsBytes: diag.originalsBytes,
                  thumbnailsBytes: diag.thumbnailsBytes,
                  catalogBytes: diag.catalogBytes,
                  tempExportsBytes:
                      diag.exportsVideoBytes +
                      diag.exportsReportBytes +
                      diag.tempBytes,
                  formatBytes: _formatBytes,
                  onClearTemp: widget.backup.busy ? null : _clearTempExports,
                ),
                const SizedBox(height: SnaparaSpace.lg),
              ],
              SnaparaHeading(s.storageExportMyDataTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.encryptedBackupTitle, style: context.sectionTitle),
                    const SizedBox(height: 2),
                    Text(
                      s.backupIncludedFreePro,
                      style: context.metadata.copyWith(
                        color: context.accentInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.encryptedBackupBody,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      '${s.backupLastSuccessLabel}: ${lastBackup == null ? s.backupNoneYetLabel : DateFormat.yMMMd(locale).add_jm().format(lastBackup.toLocal())}',
                      style: context.metadata,
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    SnaparaSwitchRow(
                      label: s.backupReminderLabel,
                      value: widget.preferences.backupReminderEnabled,
                      onChanged: widget.preferences.setBackupReminderEnabled,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaAction(
                      label: s.backupCreateAction,
                      icon: Icons.enhanced_encryption_outlined,
                      onPressed: widget.backup.busy
                          ? null
                          : _openCreateBackupSheet,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaAction(
                      label: s.backupRestoreAction,
                      icon: Icons.restore_page_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: widget.backup.busy ? null : _openRestoreSheet,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.backupFreeForAllNote,
                      textAlign: TextAlign.center,
                      style: context.metadata,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.originalZipTitle, style: context.sectionTitle),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(s.originalZipBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    _PlaintextWarningBox(
                      label: s.zipPlaintextExclusionBadge,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.zipExportAction,
                      icon: Icons.folder_zip_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: widget.backup.busy ? null : _exportOriginalZip,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.storageDeletePhotoSectionTitle,
                      style: context.sectionTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      s.storageDeletePhotoDistinctionNote,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.storageManagePhotosAction,
                      icon: Icons.photo_library_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: () => context.push('/capture/archive'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaHeading(s.eraseVaultSectionTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(s.eraseVaultDescription, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.eraseLocalVaultAction,
                      icon: Icons.delete_sweep_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: widget.backup.busy ? null : _eraseLocalVault,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaHeading(s.deleteAccountSectionTitle),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.deleteAccountDescription,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.deleteAccountAction,
                      icon: Icons.person_remove_outlined,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: widget.backup.busy ? null : _deleteAccount,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StorageBreakdownCard extends StatelessWidget {
  const _StorageBreakdownCard({
    required this.title,
    required this.originalsLabel,
    required this.thumbnailsLabel,
    required this.vaultDbLabel,
    required this.tempExportsLabel,
    required this.totalSummary,
    required this.clearTempLabel,
    required this.originalsBytes,
    required this.thumbnailsBytes,
    required this.catalogBytes,
    required this.tempExportsBytes,
    required this.formatBytes,
    required this.onClearTemp,
  });

  final String title;
  final String originalsLabel;
  final String thumbnailsLabel;
  final String vaultDbLabel;
  final String tempExportsLabel;
  final String totalSummary;
  final String clearTempLabel;
  final int originalsBytes;
  final int thumbnailsBytes;
  final int catalogBytes;
  final int tempExportsBytes;
  final String Function(int bytes) formatBytes;
  final VoidCallback? onClearTemp;

  @override
  Widget build(BuildContext context) {
    final total =
        originalsBytes + thumbnailsBytes + catalogBytes + tempExportsBytes;
    int flexFor(int bytes) =>
        total <= 0 ? 0 : ((bytes * 1000) / total).round().clamp(1, 1000);

    return SnaparaSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.sectionTitle),
          const SizedBox(height: SnaparaSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: total <= 0
                  ? ColoredBox(color: context.palette.surfaceContainerHigh)
                  : Row(
                      children: [
                        if (originalsBytes > 0)
                          Expanded(
                            flex: flexFor(originalsBytes),
                            child: ColoredBox(color: context.accentInk),
                          ),
                        if (thumbnailsBytes > 0)
                          Expanded(
                            flex: flexFor(thumbnailsBytes),
                            child: ColoredBox(
                              color: context.palette.secondary,
                            ),
                          ),
                        if (catalogBytes > 0)
                          Expanded(
                            flex: flexFor(catalogBytes),
                            child: ColoredBox(
                              color: context.palette.tertiary,
                            ),
                          ),
                        if (tempExportsBytes > 0)
                          Expanded(
                            flex: flexFor(tempExportsBytes),
                            child: ColoredBox(
                              color: context.palette.onSurfaceVariant
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          _BreakdownRow(
            icon: Icons.photo_library_outlined,
            label: originalsLabel,
            value: formatBytes(originalsBytes),
          ),
          const SnaparaDivider(),
          _BreakdownRow(
            icon: Icons.collections_outlined,
            label: thumbnailsLabel,
            value: formatBytes(thumbnailsBytes),
          ),
          const SnaparaDivider(),
          _BreakdownRow(
            icon: Icons.dns_outlined,
            label: vaultDbLabel,
            value: formatBytes(catalogBytes),
          ),
          const SnaparaDivider(),
          _BreakdownRow(
            icon: Icons.ios_share_outlined,
            label: tempExportsLabel,
            value: formatBytes(tempExportsBytes),
          ),
          const SizedBox(height: SnaparaSpace.xs),
          Text(totalSummary, style: context.metadata),
          const SizedBox(height: SnaparaSpace.xs),
          Text(
            AppLocalizations.of(context).storageClearCacheSubtitle,
            style: context.metadata,
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: clearTempLabel,
            onPressed: onClearTemp,
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final valueWidget = Text(
      value,
      style: context.secondaryText.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SnaparaSpace.sm + 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.palette.onSurfaceVariant),
          const SizedBox(width: SnaparaSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.readingText),
                if (context.expandedText) ...[
                  const SizedBox(height: 2),
                  valueWidget,
                ],
              ],
            ),
          ),
          if (!context.expandedText) ...[
            const SizedBox(width: SnaparaSpace.sm),
            Flexible(child: valueWidget),
          ],
        ],
      ),
    );
  }
}

class _PlaintextWarningBox extends StatelessWidget {
  const _PlaintextWarningBox({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = context.palette.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF332611) : const Color(0xFFFFF4E0);
    final border = isDark ? const Color(0xFF6B4C18) : const Color(0xFFD69E2E);
    final fg = isDark ? const Color(0xFFFFCA68) : const Color(0xFF7A4B00);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SnaparaSpace.md,
        vertical: SnaparaSpace.sm + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: SnaparaShape.control,
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: fg),
          const SizedBox(width: SnaparaSpace.sm),
          Expanded(
            child: Text(
              label,
              style: context.secondaryText.copyWith(
                color: fg,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PrivacyTransparencyPage extends StatefulWidget {
  const PrivacyTransparencyPage({
    this.backup,
    this.preferences,
    this.journeys,
    this.progress,
    this.onVaultDataChanged,
    this.checkDeviceLockAvailable,
    super.key,
  });

  final VaultBackupController? backup;
  final PreferencesController? preferences;
  final JourneyController? journeys;
  final ProgressController? progress;
  final VoidCallback? onVaultDataChanged;
  final Future<bool> Function()? checkDeviceLockAvailable;

  @override
  State<PrivacyTransparencyPage> createState() =>
      _PrivacyTransparencyPageState();
}

class _PrivacyTransparencyPageState extends State<PrivacyTransparencyPage> {
  String? _statusMessage;

  Future<void> _handleEraseLocalVault() async {
    final vault = widget.backup;
    if (vault == null) return;
    final s = AppLocalizations.of(context);
    final confirmed = await confirmSnaparaAction(
      context,
      title: s.eraseLocalVaultConfirm,
      confirm: s.eraseLocalVaultAction,
      cancel: s.cancelAction,
    );
    if (!confirmed || !mounted) return;
    final erased = await vault.eraseLocalVault();
    if (!mounted) return;
    if (erased) {
      setState(() => _statusMessage = s.showcaseDone);
      widget.onVaultDataChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dangerColor = context.palette.error;
    final listenables = <Listenable>[
      ?widget.backup,
      ?widget.preferences,
      ?widget.journeys,
      ?widget.progress,
    ];
    return ListenableBuilder(
      listenable: listenables.isEmpty
          ? ValueNotifier<int>(0)
          : Listenable.merge(listenables),
      builder: (context, _) {
        final busy = widget.backup?.busy ?? false;
        final prefs = widget.preferences;
        final activeJourney = widget.journeys?.activeJourney;
        final latestHeight = widget.progress?.allMeasurements
            .where((m) => m.metricKey == MeasurementMetric.height.storageKey)
            .lastOrNull;
        return SnaparaScaffold(
          dock: const SnaparaTabDock(),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SnaparaSpace.minTarget,
                ),
                child: Row(
                  children: [
                    BackButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/profile');
                        }
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaSpace.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: context.palette.outlineVariant.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SnaparaBrandMark(size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  s.showcaseBrand,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.secondaryText.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: s.showcaseProfile,
                      child: IconButton(
                        onPressed: () => context.go('/profile'),
                        icon: const Icon(Icons.person_outline_rounded),
                        tooltip: s.showcaseProfile,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.sm),
              SnaparaHeading(s.settingsPrivacyAndVault, page: true),
              const SizedBox(height: SnaparaSpace.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaSpace.md,
                    vertical: SnaparaSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: context.accentInk.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: context.accentInk.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 14,
                        color: context.accentInk,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          s.captureEncryptedBadge,
                          style: context.metadata.copyWith(
                            color: context.accentInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                SnaparaStatus(
                  _statusMessage!,
                  icon: Icons.check_circle_outline_rounded,
                ),
              ],
              const SizedBox(height: SnaparaSpace.lg),
              _PrivacyBoundaryCard(
                icon: Icons.lock_outline_rounded,
                title: s.privacyLocalEncryptionTitle,
                body: s.privacyLocalEncryptionBody,
                highlightAccent: true,
              ),
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.privacyPermissionsSectionTitle,
                      style: context.sectionTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaRow(
                      inset: 0,
                      icon: Icons.camera_alt_outlined,
                      title: s.privacyPermCamera,
                      subtitle: (prefs?.cameraPrivacyAcknowledged ?? false)
                          ? s.privacyPermGranted
                          : s.privacyPermOnDemand,
                      onTap: () =>
                          context.push('/onboarding/camera-consent?return=1'),
                    ),
                    const SnaparaDivider(),
                    SnaparaRow(
                      inset: 0,
                      icon: Icons.photo_library_outlined,
                      title: s.privacyPermPhotoLibrary,
                      subtitle: s.privacyPermOnDemand,
                    ),
                    const SnaparaDivider(),
                    SnaparaRow(
                      inset: 0,
                      icon: Icons.mic_none_rounded,
                      title: s.privacyPermMicrophone,
                      subtitle: s.privacyPermOnDemand,
                    ),
                    const SnaparaDivider(),
                    SnaparaRow(
                      inset: 0,
                      icon: Icons.favorite_border_rounded,
                      title: s.privacyPermHealth,
                      subtitle: s.privacyPermOnDemand,
                      onTap: () =>
                          context.push('/profile/health-sync/permissions'),
                    ),
                    if (prefs != null) ...[
                      const SnaparaDivider(),
                      SnaparaSwitchRow(
                        label: s.privacyPermExternalAi,
                        subtitle: prefs.externalAiConsentGranted
                            ? s.privacyPermGranted
                            : s.privacyPermNotGranted,
                        value: prefs.externalAiConsentGranted,
                        onChanged: (enabled) => prefs.saveCameraConsent(
                          privacyAcknowledged: prefs.cameraPrivacyAcknowledged,
                          externalAiConsentGranted: enabled,
                        ),
                      ),
                    ],
                    const SnaparaDivider(),
                    SnaparaRow(
                      inset: 0,
                      icon: Icons.description_outlined,
                      title: s.aboutPrivacyPolicy,
                      onTap: () => context.push('/profile/privacy-policy'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              _PrivacyBoundaryCard(
                icon: Icons.lock_outline_rounded,
                title: s.privacyLocalVaultTitle,
                body: s.privacyLocalVaultBody,
              ),
              const SizedBox(height: SnaparaSpace.md),
              _PrivacyBoundaryCard(
                icon: Icons.cloud_off_outlined,
                title: s.privacyZeroCloudTitle,
                body: s.privacyZeroCloudBody,
              ),
              if (prefs != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                SnaparaSurface(
                  child: SnaparaSwitchRow(
                    label: s.lockVaultOnAppOpenLabel,
                    subtitle: s.lockVaultOnAppOpenSubtitle,
                    value: prefs.lockVaultOnAppOpen,
                    onChanged: (enabled) async {
                      if (enabled && widget.checkDeviceLockAvailable != null) {
                        final messenger = ScaffoldMessenger.of(context);
                        final available =
                            await widget.checkDeviceLockAvailable!();
                        if (!mounted) return;
                        if (!available) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                s.vaultLockRequiresDeviceCredential,
                              ),
                            ),
                          );
                          return;
                        }
                      }
                      await prefs.setLockVaultOnAppOpen(enabled);
                    },
                  ),
                ),
              ],
              if (prefs != null) ...[
                const SizedBox(height: SnaparaSpace.md),
                SnaparaSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.privacyUnitsSectionTitle,
                        style: context.sectionTitle,
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(s.weightUnitLabel, style: context.secondaryText),
                      const SizedBox(height: SnaparaSpace.xs),
                      SnaparaSegments<WeightUnit>(
                        choices: const {
                          WeightUnit.kg: 'kg',
                          WeightUnit.lb: 'lb',
                        },
                        value: prefs.weightUnit == WeightUnit.kg
                            ? WeightUnit.kg
                            : WeightUnit.lb,
                        onChanged: prefs.setWeightUnit,
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Text(s.unitsHeightTitle, style: context.secondaryText),
                      const SizedBox(height: SnaparaSpace.xs),
                      SnaparaSegments<LengthUnit>(
                        choices: const {
                          LengthUnit.cm: 'cm',
                          LengthUnit.inch: 'in',
                          LengthUnit.ftIn: 'ft · in',
                        },
                        value: prefs.lengthUnit,
                        onChanged: prefs.setLengthUnit,
                      ),
                      const SizedBox(height: SnaparaSpace.sm),
                      SnaparaSwitchRow(
                        label: s.hideWeightTrackingLabel,
                        value: prefs.hideWeightTracking,
                        onChanged: prefs.setHideWeightTracking,
                      ),
                      if (activeJourney != null && widget.progress != null) ...[
                        const SnaparaDivider(),
                        SnaparaRow(
                          inset: 0,
                          icon: Icons.height_rounded,
                          title:
                              '${s.heightSectionTitle}: ${latestHeight == null ? '--' : UnitConverter.formatLength(latestHeight.valueMillimeters, prefs.lengthUnit, locale: locale)}',
                          onTap: () async {
                            final changed = await showMeasurementEditorSheet(
                              context,
                              controller: widget.progress!,
                              journeyId: activeJourney.id,
                              unit: prefs.lengthUnit,
                              defaultDate: DateTime.now(),
                              initialMetricKey:
                                  MeasurementMetric.height.storageKey,
                              editing: latestHeight,
                            );
                            if (changed) widget.onVaultDataChanged?.call();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: SnaparaSpace.md),
              SnaparaSurface(
                padding: EdgeInsets.zero,
                child: InkWell(
                  onTap: () => context.push('/profile/storage-backup'),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(SnaparaSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(top: 2),
                              child: Icon(
                                Icons.enhanced_encryption_outlined,
                                size: 20,
                                color: context.accentInk,
                              ),
                            ),
                            const SizedBox(width: SnaparaSpace.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: SnaparaSpace.sm,
                                    runSpacing: SnaparaSpace.xs,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        s.encryptedBackupTitle,
                                        style: context.sectionTitle,
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: SnaparaSpace.sm,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: context.palette
                                              .surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: context.palette
                                                .outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          s.backupIncludedFreePro,
                                          style: context.metadata.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: SnaparaSpace.xs),
                                  Text(
                                    s.privacyEncryptedBackupBody,
                                    style: context.readingText,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: SnaparaSpace.xs),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: context.palette.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SnaparaSpace.md),
              Container(
                padding: const EdgeInsets.all(SnaparaSpace.lg),
                decoration: BoxDecoration(
                  color: dangerColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: dangerColor.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 2),
                          child: Icon(
                            Icons.delete_forever_outlined,
                            size: 20,
                            color: dangerColor,
                          ),
                        ),
                        const SizedBox(width: SnaparaSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.privacyEraseVaultTitle,
                                style: context.sectionTitle.copyWith(
                                  color: dangerColor,
                                ),
                              ),
                              const SizedBox(height: SnaparaSpace.xs),
                              Text(
                                s.privacyEraseVaultBody,
                                style: context.readingText,
                              ),
                              const SizedBox(height: SnaparaSpace.xs),
                              Text(
                                s.privacyAccountDeletionSeparateNote,
                                style: context.secondaryText,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaAction(
                      label: s.eraseLocalVaultAction,
                      icon: Icons.delete_outline_rounded,
                      kind: SnaparaActionStyle.secondary,
                      outlined: true,
                      onPressed: widget.backup == null || busy
                          ? null
                          : _handleEraseLocalVault,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.privacyTransparencyTitle,
                      style: context.sectionTitle,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.privacyOnDeviceTitle,
                      style: context.secondaryText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(s.privacyOnDeviceBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.privacyCloudBoundaryTitle,
                      style: context.secondaryText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.privacyCloudBoundaryBody,
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    Text(
                      s.privacyUserExportsTitle,
                      style: context.secondaryText.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(s.privacyUserExportsBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    Text(s.privacyTransparencyBody, style: context.secondaryText),
                    const SizedBox(height: SnaparaSpace.md),
                    SnaparaStatus(
                      s.privacyGuaranteeBody,
                      icon: Icons.shield_outlined,
                    ),
                    const SizedBox(height: SnaparaSpace.md),
                    Text(s.privacySupportLabel, style: context.metadata),
                    const SizedBox(height: 2),
                    Text(
                      'support@snapara.app',
                      style: context.readingText.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PrivacyBoundaryCard extends StatelessWidget {
  const _PrivacyBoundaryCard({
    required this.icon,
    required this.title,
    required this.body,
    this.highlightAccent = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool highlightAccent;

  @override
  Widget build(BuildContext context) => SnaparaSurface(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 2),
          child: Icon(
            icon,
            size: 20,
            color: highlightAccent
                ? context.accentInk
                : context.palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: SnaparaSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.sectionTitle),
              const SizedBox(height: SnaparaSpace.xs),
              Text(body, style: context.readingText),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CreateBackupSheet extends StatefulWidget {
  const _CreateBackupSheet({
    required this.backup,
    required this.preferences,
  });

  final VaultBackupController backup;
  final PreferencesController preferences;

  @override
  State<_CreateBackupSheet> createState() => _CreateBackupSheetState();
}

class _CreateBackupSheetState extends State<_CreateBackupSheet> {
  final TextEditingController _passCtrl = TextEditingController();
  bool _generateKey = true;
  bool _obscurePassword = true;
  String? _errorMsg;

  @override
  void dispose() {
    _passCtrl.clear();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.backup,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaStatus(
            s.backupFreeForAllNote,
            icon: Icons.enhanced_encryption_outlined,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaStatus(
            s.backupRecoveryKeyWarning,
            icon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: SnaparaSpace.md),
          TextField(
            controller: _passCtrl,
            obscureText: _obscurePassword,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.backupPasswordLabel,
              errorText: _errorMsg,
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                tooltip: s.backupPasswordLabel,
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaSwitchRow(
            label: s.backupGenerateRecoveryKey,
            value: _generateKey,
            onChanged: (v) => setState(() => _generateKey = v),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.backupCreateAction,
            icon: Icons.enhanced_encryption_outlined,
            onPressed: widget.backup.busy
                ? null
                : () async {
                    final navigator = Navigator.of(context);
                    final password = _passCtrl.text;
                    if (password.length < 8) {
                      setState(() => _errorMsg = s.backupPasswordMinError);
                      return;
                    }
                    setState(() => _errorMsg = null);
                    final receipt = await widget.backup.createEncryptedBackup(
                      password: password,
                      enableRecoveryKey: _generateKey,
                      suggestedFileName: 'snapara_backup.snaparabak',
                    );
                    if (!mounted) return;
                    if (receipt != null) {
                      _passCtrl.clear();
                      await widget.preferences.setLastBackupAt(receipt.createdAt);
                      if (mounted) navigator.pop(receipt.recoveryKey);
                    } else {
                      setState(() => _errorMsg = s.labFailed);
                    }
                  },
          ),
        ],
      ),
    );
  }
}

class _RestoreBackupSheet extends StatefulWidget {
  const _RestoreBackupSheet({required this.backup});

  final VaultBackupController backup;

  @override
  State<_RestoreBackupSheet> createState() => _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends State<_RestoreBackupSheet> {
  final TextEditingController _secretCtrl = TextEditingController();
  bool _usingRecoveryKey = false;
  bool _obscureSecret = true;
  String? _errorMsg;

  @override
  void dispose() {
    _secretCtrl.clear();
    _secretCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final fieldLabel = _usingRecoveryKey
        ? s.backupRecoveryKeyLabel
        : s.backupPasswordLabel;
    return ListenableBuilder(
      listenable: widget.backup,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaSwitchRow(
            label: s.backupUseRecoveryKeyLabel,
            value: _usingRecoveryKey,
            onChanged: (v) => setState(() => _usingRecoveryKey = v),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          TextField(
            controller: _secretCtrl,
            obscureText: !_usingRecoveryKey && _obscureSecret,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: fieldLabel,
              errorText: _errorMsg,
              suffixIcon: _usingRecoveryKey
                  ? null
                  : IconButton(
                      onPressed: () =>
                          setState(() => _obscureSecret = !_obscureSecret),
                      tooltip: fieldLabel,
                      icon: Icon(
                        _obscureSecret
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.backupRestoreAction,
            onPressed: widget.backup.busy
                ? null
                : () async {
                    final navigator = Navigator.of(context);
                    final secret = _secretCtrl.text.trim();
                    if (secret.isEmpty) {
                      setState(() => _errorMsg = s.fieldRequiredError);
                      return;
                    }
                    setState(() => _errorMsg = null);
                    final receipt = await widget.backup.restoreEncryptedBackup(
                      secret: secret,
                      usingRecoveryKey: _usingRecoveryKey,
                    );
                    if (!mounted) return;
                    if (receipt != null) {
                      _secretCtrl.clear();
                      navigator.pop(true);
                    } else {
                      final message = switch (widget.backup.error) {
                        StorageFailure.wrongAccount =>
                          s.backupRestoreWrongAccountError,
                        StorageFailure.wrongPassword =>
                          s.backupRestoreWrongPasswordError,
                        StorageFailure.integrity ||
                        StorageFailure.invalidMedia =>
                          s.backupRestoreCorruptError,
                        _ => s.labFailed,
                      };
                      setState(() => _errorMsg = message);
                    }
                  },
          ),
        ],
      ),
    );
  }
}
