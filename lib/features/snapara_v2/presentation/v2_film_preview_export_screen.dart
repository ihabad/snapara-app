import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 43 — Snapara 2.0 Film Preview and Export.
///
/// Header `< Preview`, vertical 9:16 preview canvas with play control,
/// `Your journey. Your story.` overlay, timeline scrubber, compact specs
/// (`1080 x 1920`, `30 fps`, `Ready`), user-chosen export targets (`Reels`,
/// `TikTok`, `Shorts`), explicit non-auto-publish notice, and lime `Save film`.
class V2FilmPreviewExportScreen extends StatefulWidget {
  const V2FilmPreviewExportScreen({super.key});

  @override
  State<V2FilmPreviewExportScreen> createState() =>
      _V2FilmPreviewExportScreenState();
}

class _V2FilmPreviewExportScreenState extends State<V2FilmPreviewExportScreen> {
  double _scrubber = 0.6;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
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
              s.v2FilmPreviewTitle,
              style: const TextStyle(
                color: SnaparaV2Colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            SnaparaV2CircleIconButton(
              icon: Icons.more_horiz_rounded,
              tooltip: 'Options',
              onPressed: () {},
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SizedBox(
              width: 210,
              height: 256,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const SnaparaV2TimelineHero(height: 256),
                  const Center(
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0x88000000),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: SnaparaV2Colors.textPrimary,
                        size: 28,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Text(
                      s.v2FilmOverlayHeadline,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnaparaV2Space.sm),
          Slider(
            value: _scrubber,
            activeColor: SnaparaV2Colors.lime,
            inactiveColor: SnaparaV2Colors.surfaceElevated,
            onChanged: (v) => setState(() => _scrubber = v),
          ),
          SnaparaV2Card(
            color: SnaparaV2Colors.surface,
            padding: const EdgeInsets.all(SnaparaV2Space.md),
            child: Column(
              children: [
                _SpecRow(label: s.v2FilmFormatLabel, value: '1080 x 1920'),
                const Divider(height: 14, color: SnaparaV2Colors.hairline),
                _SpecRow(label: s.v2FilmFrameRateLabel, value: '30 fps'),
                const Divider(height: 14, color: SnaparaV2Colors.hairline),
                _SpecRow(
                  label: s.v2FilmStatusLabel,
                  value: s.v2FilmStatusReady,
                  accent: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: SnaparaV2Space.md),
          Row(
            children: [
              for (final target in ['Reels', 'TikTok', 'Shorts']) ...[
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: SnaparaV2Colors.surfaceElevated,
                      borderRadius: SnaparaV2Radius.control,
                      border: Border.all(color: SnaparaV2Colors.hairline),
                    ),
                    child: Text(
                      target,
                      style: const TextStyle(
                        color: SnaparaV2Colors.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                if (target != 'Shorts') const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: SnaparaV2Space.sm + 2),
          Text(
            s.v2FilmShareNotice,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SnaparaV2Colors.textMuted,
              fontSize: 10,
              height: 1.35,
            ),
          ),
        ],
      ),
      bottomBar: SnaparaV2PrimaryButton(
        label: s.v2FilmSaveAction,
        icon: Icons.download_outlined,
        onPressed: () => context.go(SnaparaV2Routes.filmLibrary),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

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
          style: TextStyle(
            color: accent
                ? SnaparaV2Colors.limeSoft
                : SnaparaV2Colors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
