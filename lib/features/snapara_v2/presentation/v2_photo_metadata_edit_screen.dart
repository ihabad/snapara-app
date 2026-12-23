import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 24 — Snapara 2.0 Photo Metadata Edit.
///
/// Non-destructive metadata editor: date selector, pose segmented selector
/// (`Front`, `Side`, `Back`), chapter selector, note field, read-only `Source`
/// (`Snapara capture`), read-only `Proof Seal` (`Original file cannot be
/// edited`, `Verified`), lime `Save details` CTA, `Cancel`, and confirmed
/// 5-tab bottom shell.
class V2PhotoMetadataEditScreen extends StatefulWidget {
  const V2PhotoMetadataEditScreen({
    this.onSave,
    super.key,
  });

  final VoidCallback? onSave;

  @override
  State<V2PhotoMetadataEditScreen> createState() =>
      _V2PhotoMetadataEditScreenState();
}

class _V2PhotoMetadataEditScreenState extends State<V2PhotoMetadataEditScreen> {
  final _noteController = TextEditingController(text: 'Morning capture');
  int _selectedPose = 0; // 0: Front, 1: Side, 2: Back

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.photoDetail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final poses = [
      s.v2CaptureFrameFront,
      s.v2CaptureFrameSide,
      s.v2CaptureFrameBack,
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
                        onPressed: () => _close(context),
                      ),
                      const Spacer(),
                      Text(
                        s.v2MetadataEditTitle,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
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
                        const SnaparaV2TimelineHero(height: 118),
                        const SizedBox(height: SnaparaV2Space.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '23 Dec 2026',
                                    style: TextStyle(
                                      color: SnaparaV2Colors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    s.v2ProofSealOriginalPreserved,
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
                                color: SnaparaV2Colors.lime.withValues(
                                  alpha: 0.14,
                                ),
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
                                  s.v2PhotoDetailProofVerified,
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
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: SnaparaV2Space.sm + 2,
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 15,
                                color: SnaparaV2Colors.textSecondary,
                              ),
                              SizedBox(width: SnaparaV2Space.sm + 2),
                              Expanded(
                                child: Text(
                                  '23 Dec 2026',
                                  style: TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: SnaparaV2Colors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2ReviewQualityPose,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            for (var i = 0; i < poses.length; i++) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedPose = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == _selectedPose
                                          ? SnaparaV2Colors.lime
                                          : SnaparaV2Colors.surfaceElevated,
                                      borderRadius: SnaparaV2Radius.control,
                                      border: Border.all(
                                        color: i == _selectedPose
                                            ? SnaparaV2Colors.lime
                                            : SnaparaV2Colors.hairline,
                                      ),
                                    ),
                                    child: Text(
                                      poses[i],
                                      style: TextStyle(
                                        color: i == _selectedPose
                                            ? SnaparaV2Colors.onLime
                                            : SnaparaV2Colors.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (i < poses.length - 1)
                                const SizedBox(width: 6),
                            ],
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaV2Space.md,
                            vertical: SnaparaV2Space.sm + 2,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.collections_bookmark_outlined,
                                size: 16,
                                color: SnaparaV2Colors.textSecondary,
                              ),
                              const SizedBox(width: SnaparaV2Space.sm + 2),
                              Expanded(
                                child: Text(
                                  s.v2ArchiveSearchConsistencyChapter,
                                  style: const TextStyle(
                                    color: SnaparaV2Colors.textPrimary,
                                    fontSize: 13,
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
                        const SizedBox(height: SnaparaV2Space.sm + 2),
                        Text(
                          s.v2PhotoDetailNoteLabel,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _noteController,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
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
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 16,
                                    color: SnaparaV2Colors.textMuted,
                                  ),
                                  const SizedBox(width: SnaparaV2Space.sm + 2),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.v2MetadataSourceLabel,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textMuted,
                                            fontSize: 10,
                                          ),
                                        ),
                                        Text(
                                          s.v2MirrorCaptureTag,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 16,
                                color: SnaparaV2Colors.hairline,
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    size: 16,
                                    color: SnaparaV2Colors.limeSoft,
                                  ),
                                  const SizedBox(width: SnaparaV2Space.sm + 2),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.v2ProofSealTitle,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          s.v2MetadataOriginalCannotEdit,
                                          style: const TextStyle(
                                            color: SnaparaV2Colors.textMuted,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    s.v2ProofSealVerified,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.limeSoft,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        SnaparaV2PrimaryButton(
                          label: s.v2MetadataSaveDetails,
                          onPressed: widget.onSave ?? () => _close(context),
                        ),
                        const SizedBox(height: SnaparaV2Space.xs),
                        TextButton(
                          onPressed: () => _close(context),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(
                              SnaparaV2Space.minTarget,
                              38,
                            ),
                            foregroundColor: SnaparaV2Colors.textSecondary,
                            textStyle: const TextStyle(fontSize: 13),
                          ),
                          child: Text(s.v2MetadataCancel),
                        ),
                      ],
                    ),
                  ),
                ),
                _EditBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.mirror
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.mirror
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.mirror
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
