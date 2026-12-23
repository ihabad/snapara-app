import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 27 — Snapara 2.0 Create Custom Chapter.
///
/// Header `<- Create chapter`, `Chapter name` & `Your question` inputs,
/// `Duration weeks` chips (`4`, `8`, `12`, `16`, `24`, `36`, `48`, `52`,
/// `Custom`), `Photo schedule` chips (`1 per week`, `2 per week`, `No photos`),
/// computed planned-photographs summary, non-punitive schedule note,
/// `Preferred days` toggles (`Mon`–`Sun`), and lime `Seal chapter` CTA.
class V2CreateCustomChapterScreen extends StatefulWidget {
  const V2CreateCustomChapterScreen({
    this.onSealChapter,
    super.key,
  });

  final VoidCallback? onSealChapter;

  @override
  State<V2CreateCustomChapterScreen> createState() =>
      _V2CreateCustomChapterScreenState();
}

class _V2CreateCustomChapterScreenState
    extends State<V2CreateCustomChapterScreen> {
  final _nameController = TextEditingController(text: 'My 48 Week Journey');
  final _questionController = TextEditingController(
    text: 'How does my progress change over 48 weeks?',
  );
  int _durationWeeks = 48;
  int _photosPerWeek = 2; // 1, 2, or 0
  final Set<String> _preferredDays = {'Mon', 'Wed', 'Fri'};

  static const _durations = [4, 8, 12, 16, 24, 36, 48, 52];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void dispose() {
    _nameController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final totalPlanned = _durationWeeks * _photosPerWeek;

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
              icon: Icons.arrow_back_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.chapterTemplates);
                }
              },
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Text(
              s.v2ChaptersCreateAction,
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
          Text(
            s.v2CreateChapterNameLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _nameController,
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
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.lime),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          Text(
            s.v2CreateChapterQuestionLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _questionController,
            maxLines: 2,
            style: const TextStyle(
              color: SnaparaV2Colors.textPrimary,
              fontSize: 13,
            ),
            decoration: const InputDecoration(
              filled: true,
              fillColor: SnaparaV2Colors.surfaceElevated,
              contentPadding: EdgeInsets.all(12),
              enabledBorder: OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: SnaparaV2Radius.control,
                borderSide: BorderSide(color: SnaparaV2Colors.lime),
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2CreateChapterDurationLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final w in _durations)
                _SelectableChip(
                  label: '$w',
                  selected: _durationWeeks == w,
                  onTap: () => setState(() => _durationWeeks = w),
                ),
              _SelectableChip(
                label: s.v2CreateChapterCustomChip,
                selected: !_durations.contains(_durationWeeks),
                onTap: () => setState(() => _durationWeeks = 10),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2CreateChapterPhotoScheduleLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _SelectableChip(
                  label: s.v2CreateChapterOnePerWeek,
                  selected: _photosPerWeek == 1,
                  onTap: () => setState(() => _photosPerWeek = 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SelectableChip(
                  label: s.v2CreateChapterTwoPerWeek,
                  selected: _photosPerWeek == 2,
                  onTap: () => setState(() => _photosPerWeek = 2),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SelectableChip(
                  label: s.v2CreateChapterNoPhotos,
                  selected: _photosPerWeek == 0,
                  onTap: () => setState(() => _photosPerWeek = 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.v2CreateChapterPlannedSummary(
                    totalPlanned,
                    _durationWeeks,
                    _photosPerWeek,
                  ),
                  style: const TextStyle(
                    color: SnaparaV2Colors.lime,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.v2CreateChapterNonPunitiveNote,
                  style: const TextStyle(
                    color: SnaparaV2Colors.textMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2CreateChapterPreferredDays,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in _days)
                GestureDetector(
                  onTap: () => setState(() {
                    if (!_preferredDays.add(day)) {
                      _preferredDays.remove(day);
                    }
                  }),
                  child: Container(
                    width: 40,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _preferredDays.contains(day)
                          ? SnaparaV2Colors.lime
                          : SnaparaV2Colors.surfaceElevated,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      day,
                      style: TextStyle(
                        color: _preferredDays.contains(day)
                            ? SnaparaV2Colors.onLime
                            : SnaparaV2Colors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      bottomBar: SnaparaV2PrimaryButton(
        label: s.v2CreateChapterSealAction,
        icon: Icons.check_rounded,
        onPressed:
            widget.onSealChapter ??
            () => context.go(SnaparaV2Routes.activeChapterDetail),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? SnaparaV2Colors.lime
              : SnaparaV2Colors.surfaceElevated,
          borderRadius: SnaparaV2Radius.control,
          border: Border.all(
            color: selected ? SnaparaV2Colors.lime : SnaparaV2Colors.hairline,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected
                ? SnaparaV2Colors.onLime
                : SnaparaV2Colors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
