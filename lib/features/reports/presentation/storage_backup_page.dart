import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/authentication_controller.dart';
import '../../journeys/presentation/journey_controller.dart';
import '../../settings/presentation/preferences_controller.dart';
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
    unawaited(widget.backup.loadDiagnostics());
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
              unawaited(Clipboard.setData(ClipboardData(text: key)));
              Navigator.pop(dialogContext);
            },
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
        SnackBar(content: Text('${s.zipExportAction} (${receipt.exportedCount})')),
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

  Future<void> _deleteAccount() async {
    final s = AppLocalizations.of(context);
    final ok = await confirmSnaparaAction(
      context,
      title: s.deleteAccountAction,
      confirm: s.deleteAction,
      cancel: s.cancelAction,
    );
    if (!ok || !mounted) return;
    final outcome = await widget.backup.requestAccountDeletion(
      onlineVerified: widget.auth.stage == AuthenticationStage.verified,
    );
    if (outcome == null || !mounted) return;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(s.deleteAccountAction),
        content: Text(s.deleteAccountLocalDoneBackendPending),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.showcaseDone),
          ),
        ],
      ),
    );
    if (outcome.localVaultErased && mounted) {
      widget.onVaultDataChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListenableBuilder(
      listenable: Listenable.merge([widget.backup, widget.preferences]),
      builder: (context, _) {
        final diag = widget.backup.diagnostics;
        final lastBackup = widget.preferences.lastBackupAt;

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaTopBar(
                leading: BackButton(
                  onPressed: () {
                    if (context.canPop()) context.pop();
                  },
                ),
              ),
              SnaparaHeading(s.showcaseBackup, page: true),
              const SizedBox(height: SnaparaSpace.lg),
              SnaparaSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.backupLastSuccessLabel, style: context.sectionTitle),
                    const SizedBox(height: SnaparaSpace.xs),
                    Text(
                      lastBackup == null
                          ? s.backupNoneYetLabel
                          : DateFormat.yMMMd(locale).add_jm().format(
                              lastBackup.toLocal(),
                            ),
                      style: context.secondaryText,
                    ),
                    const SizedBox(height: SnaparaSpace.sm),
                    SnaparaSwitchRow(
                      label: s.backupReminderLabel,
                      value: widget.preferences.backupReminderEnabled,
                      onChanged: widget.preferences.setBackupReminderEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SnaparaSpace.lg),
              if (widget.backup.loading && diag == null)
                SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.workspaceLoading,
                )
              else if (diag != null) ...[
                SnaparaHeading(s.storageUsedSummary),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaGroup(
                  rows: [
                    SnaparaRow(
                      icon: Icons.photo_library_outlined,
                      title: s.storageOriginalsLabel,
                      subtitle: _formatBytes(diag.originalsBytes),
                    ),
                    SnaparaRow(
                      icon: Icons.grid_view_rounded,
                      title: s.storageThumbnailsLabel,
                      subtitle: _formatBytes(diag.thumbnailsBytes),
                    ),
                    SnaparaRow(
                      icon: Icons.movie_creation_outlined,
                      title: s.storageExportsLabel,
                      subtitle: _formatBytes(
                        diag.exportsVideoBytes + diag.exportsReportBytes,
                      ),
                    ),
                    SnaparaRow(
                      icon: Icons.storage_rounded,
                      title: s.storageAvailableLabel,
                      subtitle: _formatBytes(diag.availableBytes),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaAction(
                  label: s.clearTempExportsAction,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: widget.backup.busy
                      ? null
                      : widget.backup.clearTemporaryExports,
                ),
                const SizedBox(height: SnaparaSpace.xl),
              ],
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.enhanced_encryption_outlined,
                    title: s.backupCreateAction,
                    onTap: widget.backup.busy ? null : _openCreateBackupSheet,
                  ),
                  SnaparaRow(
                    icon: Icons.restore_page_outlined,
                    title: s.backupRestoreAction,
                    onTap: widget.backup.busy ? null : _openRestoreSheet,
                  ),
                  SnaparaRow(
                    icon: Icons.folder_zip_outlined,
                    title: s.zipExportAction,
                    onTap: widget.backup.busy ? null : _exportOriginalZip,
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.xl),
              SnaparaGroup(
                rows: [
                  SnaparaRow(
                    icon: Icons.delete_sweep_outlined,
                    title: s.eraseLocalVaultAction,
                    onTap: widget.backup.busy ? null : _eraseLocalVault,
                  ),
                  SnaparaRow(
                    icon: Icons.person_remove_outlined,
                    title: s.deleteAccountAction,
                    onTap: widget.backup.busy ? null : _deleteAccount,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class PrivacyTransparencyPage extends StatelessWidget {
  const PrivacyTransparencyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return SnaparaScaffold(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaTopBar(
            leading: BackButton(
              onPressed: () {
                if (context.canPop()) context.pop();
              },
            ),
          ),
          SnaparaHeading(s.privacyTransparencyTitle, page: true),
          const SizedBox(height: SnaparaSpace.lg),
          SnaparaSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.privacyTransparencyBody, style: context.readingText),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaStatus(
                  s.privacyGuaranteeBody,
                  icon: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: SnaparaSpace.sm),
                Text('support@snapara.app', style: context.metadata),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
  String? _errorMsg;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaStatus(
          s.backupRecoveryKeyWarning,
          icon: Icons.warning_amber_rounded,
        ),
        const SizedBox(height: SnaparaSpace.md),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: s.backupPasswordLabel,
            errorText: _errorMsg,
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
          onPressed: () async {
            final navigator = Navigator.of(context);
            final password = _passCtrl.text;
            if (password.length < 8) {
              setState(() => _errorMsg = s.backupPasswordLabel);
              return;
            }
            final receipt = await widget.backup.createEncryptedBackup(
              password: password,
              enableRecoveryKey: _generateKey,
              suggestedFileName: 'snapara_backup.snaparabak',
            );
            if (!mounted) return;
            if (receipt != null) {
              await widget.preferences.setLastBackupAt(receipt.createdAt);
              if (mounted) navigator.pop(receipt.recoveryKey);
            } else {
              setState(() => _errorMsg = s.labFailed);
            }
          },
        ),
      ],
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
  String? _errorMsg;

  @override
  void dispose() {
    _secretCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaSwitchRow(
          label: s.backupGenerateRecoveryKey,
          value: _usingRecoveryKey,
          onChanged: (v) => setState(() => _usingRecoveryKey = v),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        TextField(
          controller: _secretCtrl,
          obscureText: !_usingRecoveryKey,
          decoration: InputDecoration(
            labelText: s.backupPasswordLabel,
            errorText: _errorMsg,
          ),
        ),
        const SizedBox(height: SnaparaSpace.md),
        SnaparaAction(
          label: s.backupRestoreAction,
          onPressed: () async {
            final navigator = Navigator.of(context);
            final secret = _secretCtrl.text.trim();
            if (secret.isEmpty) {
              setState(() => _errorMsg = s.fieldRequiredError);
              return;
            }
            final receipt = await widget.backup.restoreEncryptedBackup(
              secret: secret,
              usingRecoveryKey: _usingRecoveryKey,
            );
            if (!mounted) return;
            if (receipt != null) {
              navigator.pop(true);
            } else {
              setState(() => _errorMsg = s.labFailed);
            }
          },
        ),
      ],
    );
  }
}
