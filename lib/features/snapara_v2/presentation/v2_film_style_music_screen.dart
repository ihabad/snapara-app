import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 42 — Snapara 2.0 Film Style and Music.
///
/// Header `< Style and music`, `Film style` cards (`Cinematic`, `Minimal`,
/// `Documentary`), `Music` list (`Original score`, `Calm piano`, `No music`),
/// `Duration` slider (`10 sec`, `20 sec`, `30 sec`), `Date captions` toggle,
/// and lime `Preview film ->` CTA.
class V2FilmStyleMusicScreen extends StatefulWidget {
  const V2FilmStyleMusicScreen({super.key});

  @override
  State<V2FilmStyleMusicScreen> createState() => _V2FilmStyleMusicScreenState();
}

class _V2FilmStyleMusicScreenState extends State<V2FilmStyleMusicScreen> {
  int _selectedStyle = 0;
  int _selectedMusic = 0;
  double _durationSec = 20;
  bool _dateCaptions = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final styles = [
      s.v2FilmStyleCinematic,
      s.v2FilmStyleMinimal,
      s.v2FilmStyleDocumentary,
    ];
    final tracks = [
      (s.v2FilmMusicOriginal, Icons.play_circle_filled_rounded),
      (s.v2FilmMusicCalmPiano, Icons.play_circle_outline_rounded),
      (s.v2FilmMusicNone, Icons.volume_off_outlined),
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
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SnaparaV2Routes.createTransformationFilm);
                }
              },
            ),
            const SizedBox(width: SnaparaV2Space.md),
            Text(
              s.v2FilmStyleAndMusicTitle,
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
            s.v2FilmStyleHeader,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < styles.length; i++) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedStyle = i),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: SnaparaV2Colors.surface,
                        borderRadius: SnaparaV2Radius.control,
                        border: Border.all(
                          color: i == _selectedStyle
                              ? SnaparaV2Colors.lime
                              : SnaparaV2Colors.hairline,
                          width: i == _selectedStyle ? 1.4 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          const SnaparaV2TimelineHero(height: 64),
                          const SizedBox(height: 6),
                          Text(
                            styles[i],
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (i < styles.length - 1) const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Text(
            s.v2FilmMusicLabel,
            style: const TextStyle(
              color: SnaparaV2Colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < tracks.length; i++) ...[
            Material(
              color: i == _selectedMusic
                  ? SnaparaV2Colors.surfaceElevated
                  : SnaparaV2Colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: SnaparaV2Radius.control,
                side: BorderSide(
                  color: i == _selectedMusic
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.hairline,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _selectedMusic = i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SnaparaV2Space.md,
                    vertical: SnaparaV2Space.sm + 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tracks[i].$1,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        tracks[i].$2,
                        size: 20,
                        color: i == _selectedMusic
                            ? SnaparaV2Colors.lime
                            : SnaparaV2Colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: SnaparaV2Space.sm),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.v2ReviewDurationLabel,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${_durationSec.round()} sec',
                      style: const TextStyle(
                        color: SnaparaV2Colors.limeSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _durationSec,
                  min: 10,
                  max: 30,
                  divisions: 2,
                  activeColor: SnaparaV2Colors.lime,
                  inactiveColor: SnaparaV2Colors.surfaceElevated,
                  onChanged: (v) => setState(() => _durationSec = v),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '10 sec',
                      style: TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      '20 sec',
                      style: TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      '30 sec',
                      style: TextStyle(
                        color: SnaparaV2Colors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaV2Space.md,
              vertical: 6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.v2FilmDateCaptions,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        s.v2FilmDateCaptionsSub,
                        style: const TextStyle(
                          color: SnaparaV2Colors.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _dateCaptions,
                  onChanged: (v) => setState(() => _dateCaptions = v),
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
        icon: Icons.arrow_forward_rounded,
        onPressed: () => context.go(SnaparaV2Routes.filmPreviewExport),
      ),
    );
  }
}
