import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 46 — Snapara 2.0 Manual Entry.
///
/// Header `< Add record`, category tabs (`Weight`, `Activity`, `Sleep`,
/// `Note`), weight stepper (`78.4 kg`), `Date`, `Time`, explicit provenance
/// (`Manual entry` · `Recorded by you`), optional note, provenance notice,
/// lime `Save record`, and `Cancel`.
class V2ManualEntryScreen extends StatefulWidget {
  const V2ManualEntryScreen({super.key});

  @override
  State<V2ManualEntryScreen> createState() => _V2ManualEntryScreenState();
}

class _V2ManualEntryScreenState extends State<V2ManualEntryScreen> {
  final _noteController = TextEditingController();
  int _category = 0; // 0: Weight, 1: Activity, 2: Sleep, 3: Note
  double _weightKg = 78.4;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SnaparaV2Routes.fitnessDashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final categories = [
      s.v2ConnectHealthWeight,
      s.v2ConnectHealthActivity,
      s.v2ConnectHealthSleep,
      s.v2PhotoDetailNoteLabel,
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
        child: Row(
          children: [
            SnaparaV2CircleIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => _close(context),
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Text(
              s.v2ManualEntryTitle,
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
          Row(
            children: [
              for (var i = 0; i < categories.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _category = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == _category
                            ? SnaparaV2Colors.lime
                            : SnaparaV2Colors.surfaceElevated,
                        borderRadius: SnaparaV2Radius.control,
                      ),
                      child: Text(
                        categories[i],
                        style: TextStyle(
                          color: i == _category
                              ? SnaparaV2Colors.onLime
                              : SnaparaV2Colors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                if (i < categories.length - 1) const SizedBox(width: 5),
              ],
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md,
              vertical: SnaparaV2Space.lg,
            ),
            child: Column(
              children: [
                Text(
                  categories[_category],
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: SnaparaV2Space.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Decrease weight',
                      onPressed: () => setState(
                        () => _weightKg = double.parse(
                          (_weightKg - 0.1).toStringAsFixed(1),
                        ),
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: SnaparaV2Colors.surfaceElevated,
                        foregroundColor: SnaparaV2Colors.textPrimary,
                      ),
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SnaparaV2Space.lg,
                      ),
                      child: Text(
                        '${_weightKg.toStringAsFixed(1)} kg',
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Increase weight',
                      onPressed: () => setState(
                        () => _weightKg = double.parse(
                          (_weightKg + 0.1).toStringAsFixed(1),
                        ),
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: SnaparaV2Colors.surfaceElevated,
                        foregroundColor: SnaparaV2Colors.textPrimary,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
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
              children: [
                _EntryDetailRow(
                  label: s.v2ManualEntryDate,
                  value: '23 Dec 2026',
                ),
                const Divider(height: 14, color: SnaparaV2Colors.hairline),
                _EntryDetailRow(label: s.v2ManualEntryTime, value: '09:41'),
                const Divider(height: 14, color: SnaparaV2Colors.hairline),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.v2MetadataSourceLabel,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                          Text(
                            s.v2HealthDetailManualEntry,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.v2ManualEntryRecordedByYou,
                      style: const TextStyle(
                        color: SnaparaV2Colors.limeSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          TextField(
            controller: _noteController,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              hintText: s.v2BaselineNoteHint,
              hintStyle: const TextStyle(color: SnaparaV2Colors.textMuted),
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.lime),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          Text(
            s.v2ManualEntryProvenanceNotice,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaV2PrimaryButton(
            label: s.v2ManualEntrySaveAction,
            onPressed: () => context.go(SnaparaV2Routes.wearableConnection),
          ),
          const SizedBox(height: SnaparaV2Space.xs),
          TextButton(
            onPressed: () => _close(context),
            style: TextButton.styleFrom(
              foregroundColor: SnaparaV2Colors.textSecondary,
              textStyle: const TextStyle(fontSize: 12),
            ),
            child: Text(s.v2MetadataCancel),
          ),
        ],
      ),
    );
  }
}

class _EntryDetailRow extends StatelessWidget {
  const _EntryDetailRow({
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
              color: SnaparaV2Colors.textMuted,
              fontSize: 11,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
