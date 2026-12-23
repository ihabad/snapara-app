import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 14 — Snapara 2.0 Camera Permission.
///
/// Close (`X`) button, centered lime-ringed camera icon, 3 guidance rows,
/// explicit on-device privacy notice, `Allow camera` CTA, and fail-closed
/// fallback actions (`Import instead`, `Not now`).
class V2CameraPermissionScreen extends StatelessWidget {
  const V2CameraPermissionScreen({
    this.onAllowCamera,
    this.onImportInstead,
    this.onNotNow,
    super.key,
  });

  final VoidCallback? onAllowCamera;
  final VoidCallback? onImportInstead;
  final VoidCallback? onNotNow;

  void _close(BuildContext context) {
    if (onNotNow != null) {
      onNotNow!();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.emptyMirror);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final rows = [
      s.v2CameraPermRow1,
      s.v2CameraPermRow2,
      s.v2CameraPermRow3,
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
            icon: Icons.close_rounded,
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => _close(context),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SnaparaV2Space.md),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.obsidian,
                shape: BoxShape.circle,
                border: Border.all(color: SnaparaV2Colors.lime, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: SnaparaV2Colors.lime.withValues(alpha: 0.16),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                color: SnaparaV2Colors.textPrimary,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          Text(
            s.v2CameraPermTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.v2CameraPermSubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: SnaparaV2Space.lg),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SnaparaV2Space.md + 2,
                      vertical: SnaparaV2Space.md,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 17,
                          color: SnaparaV2Colors.lime,
                        ),
                        const SizedBox(width: SnaparaV2Space.md),
                        Expanded(
                          child: Text(
                            rows[i],
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < rows.length - 1)
                    const Divider(height: 1, color: SnaparaV2Colors.hairline),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md + 2,
              vertical: SnaparaV2Space.md,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 17,
                  color: SnaparaV2Colors.limeSoft,
                ),
                const SizedBox(width: SnaparaV2Space.md),
                Expanded(
                  child: Text(
                    s.v2CameraPermPrivacyNotice,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2CameraPermAllow,
            onPressed:
                onAllowCamera ?? () => context.go(SnaparaV2Routes.smartCapture),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          SizedBox(
            height: 46,
            child: OutlinedButton(
              onPressed:
                  onImportInstead ??
                  () => context.go(SnaparaV2Routes.magicImport),
              style: OutlinedButton.styleFrom(
                backgroundColor: SnaparaV2Colors.surfaceElevated,
                foregroundColor: SnaparaV2Colors.textPrimary,
                side: const BorderSide(color: SnaparaV2Colors.hairline),
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              child: Text(
                s.v2CameraPermImportInstead,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _close(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2ConnectHealthNotNow),
          ),
        ],
      ),
    );
  }
}
