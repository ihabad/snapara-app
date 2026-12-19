import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../authentication/presentation/auth_pages.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../reports/presentation/vault_backup_controller.dart';

class UnlockVaultView extends StatelessWidget {
  const UnlockVaultView({
    required this.onUnlockBiometric,
    this.unlockFailed = false,
    this.backup,
    this.onVaultRestored,
    this.onSignOut,
    super.key,
  });

  final VoidCallback onUnlockBiometric;
  final bool unlockFailed;
  final VaultBackupController? backup;
  final VoidCallback? onVaultRestored;
  final VoidCallback? onSignOut;

  Future<void> _openPasscodeOrRecoverySheet(BuildContext context) async {
    final s = AppLocalizations.of(context);
    await showSnaparaSheet<void>(
      context,
      title: s.unlockPasscodeRecoveryAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaSurface(
            padding: EdgeInsets.zero,
            child: SnaparaGroup(
              surface: false,
              rows: [
                SnaparaRow(
                  icon: Icons.pin_outlined,
                  title: s.unlockPasscodeDeviceTitle,
                  subtitle: s.unlockPasscodeDeviceBody,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    onUnlockBiometric();
                  },
                ),
                SnaparaRow(
                  icon: Icons.vpn_key_outlined,
                  title: s.unlockRestoreRecoveryAction,
                  subtitle: s.unlockRecoveryHint,
                  onTap: backup == null
                      ? null
                      : () async {
                          Navigator.pop(sheetCtx);
                          await _startRecoveryKeyRestore(context, backup!);
                        },
                ),
              ],
            ),
          ),
          if (backup == null) ...[
            const SizedBox(height: SnaparaSpace.md),
            SnaparaStatus(
              s.unlockRecoveryHint,
              icon: Icons.info_outline_rounded,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _startRecoveryKeyRestore(
    BuildContext context,
    VaultBackupController backupController,
  ) async {
    final s = AppLocalizations.of(context);
    final restored = await showSnaparaSheet<bool>(
      context,
      title: s.backupRestoreAction,
      closeLabel: s.showcaseClose,
      builder: (sheetCtx) => _VaultRecoveryKeySheet(backup: backupController),
    );
    if (restored == true && context.mounted) {
      onVaultRestored?.call();
      onUnlockBiometric();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: SnaparaSpace.lg),
        Center(
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.2),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const SnaparaBrandMark(size: 52),
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Text(
          s.showcaseBrand,
          textAlign: TextAlign.center,
          style: context.sectionTitle.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          s.showcaseWelcomeTitle,
          textAlign: TextAlign.center,
          style: context.metadata.copyWith(color: palette.onSurfaceVariant),
        ),
        const SizedBox(height: SnaparaSpace.xl),
        SnaparaHeading(
          s.unlockVaultTitle,
          page: true,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(
          s.unlockVaultSubtitle,
          textAlign: TextAlign.center,
          style: context.secondaryText.copyWith(
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: SnaparaShape.surface,
            border: Border.all(
              color: palette.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (unlockFailed) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.errorContainer.withValues(alpha: 0.35),
                      borderRadius: SnaparaShape.control,
                      border: Border.all(
                        color: palette.error.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(SnaparaSpace.sm),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: palette.error,
                          ),
                          const SizedBox(width: SnaparaSpace.xs + 2),
                          Expanded(
                            child: Text(
                              s.vaultUnlockFailedBanner,
                              style: context.metadata.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: SnaparaSpace.md),
                ],
                Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.primary.withValues(alpha: 0.1),
                      borderRadius: SnaparaShape.surface,
                      boxShadow: [
                        BoxShadow(
                          color: palette.primary.withValues(alpha: 0.16),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.fingerprint_rounded,
                      size: 36,
                      color: palette.primary,
                    ),
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaAction(
                  label: s.unlockBiometricAction,
                  onPressed: onUnlockBiometric,
                ),
                const SizedBox(height: SnaparaSpace.md),
                const SnaparaDivider(),
                const SizedBox(height: SnaparaSpace.md),
                SnaparaAction(
                  label: s.unlockPasscodeRecoveryAction,
                  icon: Icons.vpn_key_outlined,
                  kind: SnaparaActionStyle.secondary,
                  outlined: true,
                  onPressed: () => _openPasscodeOrRecoverySheet(context),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaSpace.md,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: palette.outlineVariant.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            s.captureEncryptedBadge,
                            overflow: TextOverflow.ellipsis,
                            style: context.metadata.copyWith(
                              color: palette.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.authSplashLocalFirstCaption,
                  textAlign: TextAlign.center,
                  style: context.metadata.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onSignOut != null) ...[
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.authSignOut,
            icon: Icons.logout_rounded,
            kind: SnaparaActionStyle.plain,
            onPressed: onSignOut,
          ),
        ],
      ],
    );
  }
}

class _VaultRecoveryKeySheet extends StatefulWidget {
  const _VaultRecoveryKeySheet({required this.backup});

  final VaultBackupController backup;

  @override
  State<_VaultRecoveryKeySheet> createState() => _VaultRecoveryKeySheetState();
}

class _VaultRecoveryKeySheetState extends State<_VaultRecoveryKeySheet> {
  final TextEditingController _keyCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _keyCtrl.clear();
    _keyCtrl.dispose();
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
          TextField(
            controller: _keyCtrl,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: s.backupRecoveryKeyLabel,
              errorText: _errorText,
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label: s.backupRestoreAction,
            onPressed: widget.backup.busy
                ? null
                : () async {
                    final navigator = Navigator.of(context);
                    final key = _keyCtrl.text.trim();
                    if (key.isEmpty) {
                      setState(() => _errorText = s.fieldRequiredError);
                      return;
                    }
                    setState(() => _errorText = null);
                    final receipt = await widget.backup.restoreEncryptedBackup(
                      secret: key,
                      usingRecoveryKey: true,
                    );
                    if (!mounted) return;
                    if (receipt != null) {
                      _keyCtrl.clear();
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
                      setState(() => _errorText = message);
                    }
                  },
          ),
        ],
      ),
    );
  }
}
