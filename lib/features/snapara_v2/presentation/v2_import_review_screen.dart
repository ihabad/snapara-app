import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 09 — Snapara 2.0 Import Review.
///
/// Reviews selected photos before importing: possible duplicate resolution
/// (`Keep both` / `Remove one`), date check (`14 Jun 2025` + `Change`),
/// compact summary rows (`Ready to import`, `Needs review`, `Originals
/// preserved`), lime `Import N photos` CTA, and `Back to selection`.
class V2ImportReviewScreen extends StatefulWidget {
  const V2ImportReviewScreen({
    this.initialSelectedCount = 5,
    this.onConfirmImport,
    super.key,
  });

  final int initialSelectedCount;
  final ValueChanged<int>? onConfirmImport;

  @override
  State<V2ImportReviewScreen> createState() => _V2ImportReviewScreenState();
}

class _V2ImportReviewScreenState extends State<V2ImportReviewScreen> {
  late int _selectedCount = widget.initialSelectedCount;
  bool _duplicateRemoved = false;
  String _checkedDate = '14 Jun 2025';
  bool _dateVerified = false;

  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.magicImport);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final needsReview = _dateVerified ? 0 : 1;
    final readyCount = (_selectedCount - needsReview).clamp(0, _selectedCount);

    return SnaparaV2EntryScaffold(
      backgroundColor: SnaparaV2Colors.canvas,
      topBar: Padding(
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
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => _handleBack(context),
            ),
            const Spacer(),
            Text(
              s.appTitle.toUpperCase(),
              style: const TextStyle(
                color: SnaparaV2Colors.textMuted,
                fontSize: 10,
                letterSpacing: 3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.v2ImportReviewTitle,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.v2ImportReviewSelectedCount(_selectedCount),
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
                Row(
                  children: [
                    const Icon(
                      Icons.copy_outlined,
                      size: 15,
                      color: SnaparaV2Colors.limeSoft,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.v2ImportReviewPossibleDuplicate,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      s.v2ImportReviewTwoPhotos,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.sm + 2),
                Row(
                  children: [
                    const Expanded(
                      child: _DuplicateThumb(label: 'Jun 2025'),
                    ),
                    const SizedBox(width: SnaparaV2Space.sm),
                    Expanded(
                      child: Opacity(
                        opacity: _duplicateRemoved ? 0.35 : 1.0,
                        child: const _DuplicateThumb(label: 'Jan 2025'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.sm + 2),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            if (_duplicateRemoved) {
                              _duplicateRemoved = false;
                              _selectedCount = widget.initialSelectedCount;
                            }
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: !_duplicateRemoved
                              ? SnaparaV2Colors.surfaceElevated
                              : Colors.transparent,
                          foregroundColor: SnaparaV2Colors.textPrimary,
                          side: BorderSide(
                            color: !_duplicateRemoved
                                ? SnaparaV2Colors.lime
                                : SnaparaV2Colors.hairline,
                          ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: SnaparaV2Radius.control,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        child: Text(
                          s.v2ImportReviewKeepBoth,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: SnaparaV2Space.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            if (!_duplicateRemoved && _selectedCount > 1) {
                              _duplicateRemoved = true;
                              _selectedCount = widget.initialSelectedCount - 1;
                            }
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _duplicateRemoved
                              ? SnaparaV2Colors.surfaceElevated
                              : Colors.transparent,
                          foregroundColor: SnaparaV2Colors.textPrimary,
                          side: BorderSide(
                            color: _duplicateRemoved
                                ? SnaparaV2Colors.lime
                                : SnaparaV2Colors.hairline,
                          ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: SnaparaV2Radius.control,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        child: Text(
                          s.v2ImportReviewRemoveOne,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: SnaparaV2Colors.limeSoft,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.v2ImportReviewCheckDate,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaV2Space.sm + 2),
                Row(
                  children: [
                    const SizedBox(
                      width: 52,
                      height: 52,
                      child: SnaparaV2TimelineHero(height: 52),
                    ),
                    const SizedBox(width: SnaparaV2Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _checkedDate,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.v2ImportReviewNowQuestion,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _checkedDate = _dateVerified
                              ? '14 Jun 2025'
                              : '15 Jun 2025';
                          _dateVerified = true;
                        });
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: SnaparaV2Colors.lime,
                      ),
                      child: Text(
                        s.v2ImportReviewChange,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md + 2,
              vertical: SnaparaV2Space.sm,
            ),
            child: Column(
              children: [
                _SummaryRow(
                  label: s.v2ImportReviewReadyToImport,
                  value: '$readyCount',
                ),
                const Divider(height: 16, color: SnaparaV2Colors.hairline),
                _SummaryRow(
                  label: s.v2ImportReviewNeedsReview,
                  value: '$needsReview',
                ),
                const Divider(height: 16, color: SnaparaV2Colors.hairline),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.v2ImportReviewOriginalsPreserved,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      s.v2ImportReviewYes,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: SnaparaV2Colors.lime,
                    ),
                  ],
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
            label: s.v2MagicImportAction(_selectedCount),
            onPressed: () {
              if (widget.onConfirmImport != null) {
                widget.onConfirmImport!(_selectedCount);
              } else {
                context.go(SnaparaV2Routes.connectHealth);
              }
            },
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _handleBack(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(SnaparaV2Space.minTarget, 40),
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(s.v2ImportReviewBackToSelection),
          ),
        ],
      ),
    );
  }
}

class _DuplicateThumb extends StatelessWidget {
  const _DuplicateThumb({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SnaparaV2TimelineHero(height: 76),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: SnaparaV2Colors.textMuted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
