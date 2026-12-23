import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 41 — Snapara 2.0 Create Transformation Film.
///
/// Header `< Create film`, source summary (`48 Week Journey`, `24 photos
/// selected`), `Photo selection` segmented control (`AI Auto`, `Manual`,
/// `AI + Edit`), 5-column chronological strip (`Jan`, `Mar`, `Jun`, `Sep`,
/// `Dec`), summary rows (`Style`, `Music`, `Duration`), explicit `Made with
/// Snapara closing frame` toggle, and lime `Preview film` CTA.
class V2CreateTransformationFilmScreen extends StatefulWidget {
  const V2CreateTransformationFilmScreen({super.key});

  @override
  State<V2CreateTransformationFilmScreen> createState() =>
      _V2CreateTransformationFilmScreenState();
}

class _V2CreateTransformationFilmScreenState
    extends State<V2CreateTransformationFilmScreen> {
  int _selectionMode = 2; // 0: AI Auto, 1: Manual, 2: AI + Edit
  bool _closingFrame = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final modes = [s.v2FilmAiAuto, s.v2FilmManual, s.v2FilmAiEdit];
    const months = ['Jan', 'Mar', 'Jun', 'Sep', 'Dec'];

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
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.filmLibrary);
                }
              },
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Text(
              s.v2MirrorCreateFilmAction,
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
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Row(
              children: [
                const SizedBox(
                  width: 56,
                  height: 76,
                  child: SnaparaV2TimelineHero(height: 76),
                ),
                const SizedBox(width: SnaparaV2Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.v2FilmFortyEightWeek,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Jan 2026 to Dec 2026',
                        style: TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.v2FilmPhotosSelected24,
                        style: const TextStyle(
                          color: SnaparaV2Colors.limeSoft,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2FilmPhotoSelection,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < modes.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectionMode = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == _selectionMode
                            ? SnaparaV2Colors.lime
                            : SnaparaV2Colors.surfaceElevated,
                        borderRadius: SnaparaV2Radius.control,
                        border: Border.all(
                          color: i == _selectionMode
                              ? SnaparaV2Colors.lime
                              : SnaparaV2Colors.hairline,
                        ),
                      ),
                      child: Text(
                        modes[i],
                        style: TextStyle(
                          color: i == _selectionMode
                              ? SnaparaV2Colors.onLime
                              : SnaparaV2Colors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                if (i < modes.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          Row(
            children: [
              for (var i = 0; i < months.length; i++) ...[
                Expanded(
                  child: Column(
                    children: [
                      const SnaparaV2TimelineHero(height: 54),
                      const SizedBox(height: 3),
                      Text(
                        months[i],
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < months.length - 1) const SizedBox(width: 5),
              ],
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _FilmNavRow(
                  label: s.v2FilmStyleLabel,
                  value: s.v2FilmStyleCinematic,
                  onTap: () => context.go(SnaparaV2Routes.filmStyleMusic),
                ),
                const Divider(height: 1, color: SnaparaV2Colors.hairline),
                _FilmNavRow(
                  label: s.v2FilmMusicLabel,
                  value: s.v2FilmMusicOriginal,
                  onTap: () => context.go(SnaparaV2Routes.filmStyleMusic),
                ),
                const Divider(height: 1, color: SnaparaV2Colors.hairline),
                _FilmNavRow(
                  label: s.v2ReviewDurationLabel,
                  value: s.v2FilmDuration20s,
                  onTap: () => context.go(SnaparaV2Routes.filmStyleMusic),
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md,
              vertical: 4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.v2FilmClosingFrame,
                    style: const TextStyle(
                      color: SnaparaV2Colors.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Switch(
                  value: _closingFrame,
                  onChanged: (v) => setState(() => _closingFrame = v),
                  activeTrackColor: SnaparaV2Colors.lime,
                  activeThumbColor: SnaparaV2Colors.onLime,
                  inactiveTrackColor: SnaparaV2Colors.surfaceElevated,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomBar: SnaparaV2PrimaryButton(
        label: s.v2FilmPreviewAction,
        icon: Icons.play_arrow_rounded,
        onPressed: () => context.go(SnaparaV2Routes.filmPreviewExport),
      ),
    );
  }
}

class _FilmNavRow extends StatelessWidget {
  const _FilmNavRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SnaparaV2Space.md,
          vertical: SnaparaV2Space.sm + 4,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: SnaparaV2Colors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: SnaparaV2Colors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: SnaparaV2Colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
