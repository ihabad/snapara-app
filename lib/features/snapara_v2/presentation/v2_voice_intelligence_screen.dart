import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/snapara_v2_shell.dart';
import '../theme/snapara_v2_tokens.dart';

/// Screen 34 — Snapara 2.0 Voice Intelligence.
///
/// Top bar with `X`, `SNAPARA` / `Voice Intelligence`, `Ask your
/// transformation`, `Listening.` status pill, centered radial waveform around
/// lime mic icon, live transcript card, suggested chips, explicit per-question
/// voice scope notice (`Voice is processed only for this question.`), `Stop` +
/// lime `Ask`, and confirmed 5-tab bottom shell.
class V2VoiceIntelligenceScreen extends StatefulWidget {
  const V2VoiceIntelligenceScreen({super.key});

  @override
  State<V2VoiceIntelligenceScreen> createState() =>
      _V2VoiceIntelligenceScreenState();
}

class _V2VoiceIntelligenceScreenState extends State<V2VoiceIntelligenceScreen> {
  bool _listening = true;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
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
                        icon: Icons.close_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(SnaparaV2Routes.intelligenceHome);
                          }
                        },
                      ),
                      const Spacer(),
                      Column(
                        children: [
                          Text(
                            s.appTitle.toUpperCase(),
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 10,
                              letterSpacing: 3,
                            ),
                          ),
                          Text(
                            s.v2VoiceTitle,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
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
                        Text(
                          s.v2IntelAskCardTitle,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textPrimary,
                            fontSize: 26,
                            height: 1.12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _listening
                                    ? SnaparaV2Colors.lime
                                    : SnaparaV2Colors.textMuted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.v2VoiceListening,
                              style: const TextStyle(
                                color: SnaparaV2Colors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.lg),
                        Center(
                          child: SizedBox(
                            width: 170,
                            height: 170,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const CustomPaint(
                                  size: Size(170, 170),
                                  painter: _RadialWaveformPainter(),
                                ),
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: SnaparaV2Colors.surfaceElevated,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: SnaparaV2Colors.lime.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.mic_none_rounded,
                                    color: SnaparaV2Colors.lime,
                                    size: 28,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.lg),
                        SnaparaV2Card(
                          color: SnaparaV2Colors.surface,
                          padding: const EdgeInsets.all(SnaparaV2Space.md),
                          child: Text(
                            s.v2IntelSuggest1,
                            style: const TextStyle(
                              color: SnaparaV2Colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final chip in [
                              s.v2VoiceChipShowEvidence,
                              s.v2VoiceChipConsistentPeriod,
                              s.v2VoiceChipCreateReport,
                            ])
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: SnaparaV2Colors.surfaceElevated,
                                  borderRadius: SnaparaV2Radius.pill,
                                  border: Border.all(
                                    color: SnaparaV2Colors.hairline,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  child: Text(
                                    chip,
                                    style: const TextStyle(
                                      color: SnaparaV2Colors.textSecondary,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Text(
                          s.v2VoiceScopeNotice,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SnaparaV2Colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: SnaparaV2Space.md),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: OutlinedButton(
                                  onPressed: () => setState(
                                    () => _listening = !_listening,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        SnaparaV2Colors.surfaceElevated,
                                    foregroundColor:
                                        SnaparaV2Colors.textPrimary,
                                    side: const BorderSide(
                                      color: SnaparaV2Colors.hairline,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: SnaparaV2Radius.control,
                                    ),
                                  ),
                                  child: Text(
                                    s.v2VoiceStopAction,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: SnaparaV2Space.sm),
                            Expanded(
                              child: SnaparaV2PrimaryButton(
                                label: s.v2VoiceAskAction,
                                onPressed: () =>
                                    context.go(SnaparaV2Routes.evidenceAnswer),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                _VoiceBottomNav(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadialWaveformPainter extends CustomPainter {
  const _RadialWaveformPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const bars = 44;
    const innerR = 54.0;
    for (var i = 0; i < bars; i++) {
      final angle = (i / bars) * math.pi * 2;
      final amp = 10.0 + ((i * 7) % 16);
      final paint = Paint()
        ..color = i.isEven
            ? SnaparaV2Colors.lime
            : SnaparaV2Colors.textMuted.withValues(alpha: 0.45)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      final p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (innerR + amp),
        center.dy + math.sin(angle) * (innerR + amp),
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VoiceBottomNav extends StatelessWidget {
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
                  color: tab == SnaparaV2Tab.intelligence
                      ? SnaparaV2Colors.lime
                      : SnaparaV2Colors.textMuted,
                ),
                const SizedBox(height: 2),
                Text(
                  tab.label(s),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: tab == SnaparaV2Tab.intelligence
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: tab == SnaparaV2Tab.intelligence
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
