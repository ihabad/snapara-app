import 'package:material_ui/material_ui.dart';

import 'snapara_dashboard_screen.dart';

enum CaptureStudioStage { framing, uploading, generating, ready }

/// Camera framing guide placeholder, check-in upload state, simulation
/// generation progress state, and a Logged vs. Simulated comparison slider.
class SnaparaCaptureStudioScreen extends StatefulWidget {
  const SnaparaCaptureStudioScreen({
    this.initialStage = CaptureStudioStage.framing,
    super.key,
  });

  final CaptureStudioStage initialStage;

  @override
  State<SnaparaCaptureStudioScreen> createState() =>
      _SnaparaCaptureStudioScreenState();
}

class _SnaparaCaptureStudioScreenState
    extends State<SnaparaCaptureStudioScreen> {
  late CaptureStudioStage _stage = widget.initialStage;
  double _comparisonSplit = 0.5;

  String get _stageLabel => switch (_stage) {
    CaptureStudioStage.framing => 'FRAMING GUIDE READY',
    CaptureStudioStage.uploading => 'ENCRYPTING & SAVING CHECK-IN',
    CaptureStudioStage.generating => 'GENERATING AI SIMULATION (68%)',
    CaptureStudioStage.ready => 'COMPARISON READY',
  };

  @override
  Widget build(BuildContext context) {
    final simulatedPct = (_comparisonSplit * 100).round();
    final loggedPct = 100 - simulatedPct;

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Capture Studio',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _stageLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: SnaparaTokens.accentSoft,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceBase,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: SnaparaTokens.accentLime.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _stage == CaptureStudioStage.framing
                              ? Icons.center_focus_strong_outlined
                              : _stage == CaptureStudioStage.ready
                              ? Icons.compare_outlined
                              : Icons.sync_rounded,
                          size: 32,
                          color: SnaparaTokens.accentLime,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _stage == CaptureStudioStage.framing
                              ? 'Align shoulders & hips inside guide'
                              : _stage == CaptureStudioStage.uploading
                              ? 'Saving encrypted local check-in...'
                              : _stage == CaptureStudioStage.generating
                              ? 'Building illustrative 12-week preview...'
                              : 'Logged $loggedPct%  •  Simulated $simulatedPct%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_stage == CaptureStudioStage.uploading ||
                    _stage == CaptureStudioStage.generating) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _stage == CaptureStudioStage.uploading
                          ? 0.42
                          : 0.68,
                      minHeight: 6,
                      backgroundColor: SnaparaTokens.surfaceCard,
                      color: SnaparaTokens.accentLime,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in CaptureStudioStage.values)
                      ChoiceChip(
                        label: Text(s.name.toUpperCase()),
                        selected: _stage == s,
                        selectedColor: SnaparaTokens.accentLime,
                        backgroundColor: SnaparaTokens.surfaceCard,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _stage == s
                              ? SnaparaTokens.bgPure
                              : SnaparaTokens.textMuted,
                        ),
                        side: const BorderSide(
                          color: SnaparaTokens.borderHairline,
                        ),
                        onSelected: (_) => setState(() => _stage = s),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SnaparaGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Logged vs. Simulated',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '$loggedPct% / $simulatedPct%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.accentSoft,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _comparisonSplit,
                  activeColor: SnaparaTokens.accentLime,
                  inactiveColor: SnaparaTokens.surfaceCard,
                  onChanged: (v) => setState(() => _comparisonSplit = v),
                ),
                const Text(
                  'AI-generated simulations are illustrative visual projections only—not guaranteed outcomes or medical advice. Operated by Flashframe Management LLC.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
