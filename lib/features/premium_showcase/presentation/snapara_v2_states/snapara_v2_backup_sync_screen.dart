import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 20: Backup & Sync.
/// Encrypted local archive export/import progress view with "100% On-Device"
/// badge.
class SnaparaV2BackupSyncScreen extends StatelessWidget {
  const SnaparaV2BackupSyncScreen({
    this.exportProgress = 0.68,
    this.archiveFilename = 'backup_snapara_20261222.enc',
    this.writtenMb = 16.4,
    this.totalMb = 24.2,
    this.onBack,
    this.onExportArchive,
    this.onImportBackup,
    super.key,
  });

  final double exportProgress;
  final String archiveFilename;
  final double writtenMb;
  final double totalMb;
  final VoidCallback? onBack;
  final VoidCallback? onExportArchive;
  final VoidCallback? onImportBackup;

  @override
  Widget build(BuildContext context) {
    final pct = (exportProgress.clamp(0.0, 1.0) * 100).round();

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ENCRYPTED LOCAL BACKUP',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Vault Export & Archive',
              style: TextStyle(
                fontSize: 11,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF102216),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.greenAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 22,
                      color: Colors.greenAccent,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '100% On-Device',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Zero Cloud Synchronization · Protected by libsodium',
                            style: TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Exporting Encrypted Archive',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$pct% Complete',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: exportProgress.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: SnaparaTokens.surfaceBase,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          SnaparaTokens.accentLime,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Writing $archiveFilename · ${writtenMb.toStringAsFixed(1)} MB of ${totalMb.toStringAsFixed(1)} MB · SQLCipher AES-256',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: SnaparaTokens.accentLime,
                          foregroundColor: SnaparaTokens.bgPure,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onExportArchive,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text(
                          'EXPORT ENCRYPTED ARCHIVE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Import Existing Local Vault',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Restore from previous encrypted backup file',
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SnaparaTokens.textPrimary,
                          side: const BorderSide(
                            color: SnaparaTokens.borderHairline,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: onImportBackup,
                        child: const Text(
                          'IMPORT BACKUP FILE',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
