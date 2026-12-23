import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 58 — Snapara 2.0 Delete Account Confirmation.
///
/// Strictly fail-closed permanent deletion: `Delete permanently` remains
/// disabled until the user types exact `DELETE`, and explicitly states that
/// store subscriptions must be cancelled separately.
class V2DeleteAccountConfirmationScreen extends StatefulWidget {
  const V2DeleteAccountConfirmationScreen({
    this.onConfirmDelete,
    super.key,
  });

  final VoidCallback? onConfirmDelete;

  @override
  State<V2DeleteAccountConfirmationScreen> createState() =>
      _V2DeleteAccountConfirmationScreenState();
}

class _V2DeleteAccountConfirmationScreenState
    extends State<V2DeleteAccountConfirmationScreen> {
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  bool get _canDelete => _confirmController.text.trim() == 'DELETE';

  void _keepAccount(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.exportDelete);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final consequences = [
      s.v2DeleteConseq1,
      s.v2DeleteConseq2,
      s.v2DeleteConseq3,
      s.v2DeleteConseq4,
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
            icon: Icons.arrow_back_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => _keepAccount(context),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: SnaparaV2Colors.error.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: SnaparaV2Colors.error.withValues(alpha: 0.45),
                ),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: SnaparaV2Colors.error,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2DeleteConfirmTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.v2DeleteConfirmSubtitle,
            textAlign: TextAlign.center,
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
              children: [
                for (var i = 0; i < consequences.length; i++) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: SnaparaV2Colors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          consequences[i],
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (i < consequences.length - 1)
                    const Divider(height: 14, color: SnaparaV2Colors.hairline),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: () => context.go(SnaparaV2Routes.exportDelete),
              child: Padding(
                padding: const EdgeInsets.all(SnaparaV2Space.md),
                child: Row(
                  children: [
                    const Icon(
                      Icons.download_outlined,
                      size: 17,
                      color: SnaparaV2Colors.textSecondary,
                    ),
                    const SizedBox(width: SnaparaV2Space.sm + 2),
                    Expanded(
                      child: Text(
                        s.v2DeleteExportFirst,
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
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2DeleteTypeLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _confirmController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 13,
            ),
            decoration: const InputDecoration(
              hintText: 'DELETE',
              hintStyle: TextStyle(color: SnaparaV2Colors.textMuted),
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.error),
              ),
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _canDelete
                  ? (widget.onConfirmDelete ??
                        () => context.go(SnaparaV2Routes.loginRecovery))
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: SnaparaV2Colors.error,
                foregroundColor: SnaparaV2Colors.textPrimary,
                disabledBackgroundColor: SnaparaV2Colors.error.withValues(
                  alpha: 0.2,
                ),
                disabledForegroundColor: SnaparaV2Colors.textMuted,
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              child: Text(s.v2DeletePermanently),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: () => _keepAccount(context),
              style: OutlinedButton.styleFrom(
                backgroundColor: SnaparaV2Colors.surfaceElevated,
                foregroundColor: SnaparaV2Colors.limeSoft,
                side: BorderSide(
                  color: SnaparaV2Colors.lime.withValues(alpha: 0.45),
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              child: Text(s.v2DeleteKeepAccount),
            ),
          ),
        ],
      ),
    );
  }
}
