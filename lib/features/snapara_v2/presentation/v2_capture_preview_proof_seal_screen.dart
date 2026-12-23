import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 16 — Snapara 2.0 Capture Preview and Proof Seal.
///
/// Header `< Review capture`, date badge (`23 Dec 2026`), framing chip
/// (`Front`), preview frame, quality rows (`Lighting`, `Framing`, `Pose`,
/// `Distance`), honest `Proof Seal` integrity card, `Save to Archive` CTA,
/// and `Retake`.
class V2CapturePreviewProofSealScreen extends StatelessWidget {
  const V2CapturePreviewProofSealScreen({
    this.dateLabel = '23 Dec 2026',
    this.timestampLabel = '23 Dec 2026 09:41',
    this.hashSummary = 'Hash  8F42·C91A',
    this.framingLabel,
    this.onSave,
    this.onRetake,
    super.key,
  });

  final String dateLabel;
  final String timestampLabel;
  final String hashSummary;
  final String? framingLabel;
  final VoidCallback? onSave;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final framing = framingLabel ?? s.v2CaptureFrameFront;
    final checks = [
      (s.v2ReviewQualityLighting, s.v2ReviewQualityGood),
      (s.v2ReviewQualityFraming, s.v2ReviewQualityAligned),
      (s.v2ReviewQualityPose, s.v2ReviewQualitySimilar),
      (s.v2ReviewQualityDistance, s.v2ReviewQualityGood),
    ];

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          SnaparaV2Space.gutter,
          SnaparaV2Space.sm,
          SnaparaV2Space.gutter,
          SnaparaV2Space.xs,
        ),
        child: Row(
          children: [
            SnaparaV2CircleIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (onRetake != null) {
                  onRetake!();
                } else if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.smartCapture);
                }
              },
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Text(
              s.v2ReviewCaptureTitle,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              const SnaparaV2TimelineHero(height: 158),
              Positioned(
                left: 10,
                top: 10,
                child: _OverlayChip(
                  icon: Icons.calendar_today_outlined,
                  label: dateLabel,
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: _OverlayChip(label: framing),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md + 2,
              vertical: SnaparaV2Space.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < checks.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: SnaparaV2Colors.lime,
                        ),
                        const SizedBox(width: SnaparaV2Space.sm + 2),
                        Expanded(
                          child: Text(
                            checks[i].$1,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          checks[i].$2,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < checks.length - 1)
                    const Divider(height: 1, color: SnaparaV2Colors.hairline),
                ],
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.obsidian,
                        borderRadius: SnaparaV2Radius.control,
                        border: Border.all(
                          color: SnaparaV2Colors.lime.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: SnaparaV2Colors.limeSoft,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: SnaparaV2Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.v2ProofSealTitle,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            s.v2ProofSealOriginalPreserved,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$timestampLabel · $hashSummary',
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
                        color: SnaparaV2Colors.lime.withValues(alpha: 0.14),
                        borderRadius: SnaparaV2Radius.pill,
                        border: Border.all(
                          color: SnaparaV2Colors.limeSoft.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: Text(
                          s.v2ProofSealVerified,
                          style: const TextStyle(
                            color: SnaparaV2Colors.limeSoft,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.sm + 2),
                Text(
                  s.v2ProofSealIntegrityNote,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                    height: 1.35,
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
            label: s.v2ReviewSaveToArchive,
            onPressed: onSave ?? () => context.go('/today'),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed:
                  onRetake ?? () => context.go(SnaparaV2Routes.smartCapture),
              style: OutlinedButton.styleFrom(
                backgroundColor: SnaparaV2Colors.surfaceElevated,
                foregroundColor: SnaparaV2Colors.textPrimary,
                side: const BorderSide(color: SnaparaV2Colors.hairline),
                shape: const RoundedRectangleBorder(
                  borderRadius: SnaparaV2Radius.control,
                ),
              ),
              child: Text(
                s.v2ReviewRetake,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip({
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SnaparaV2Colors.canvas.withValues(alpha: 0.78),
        borderRadius: SnaparaV2Radius.pill,
        border: Border.all(color: SnaparaV2Colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 11, color: SnaparaV2Colors.textSecondary),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
