import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 08: Simulation Results.
/// Side-by-side "VERIFIED CHECK-IN" vs. "AI PROJECTION" comparison slider
/// with clear provenance badges, Lean Mass / Symmetry / Confidence pills,
/// and "SAVE TO PRIVATE VAULT" CTA.
class SnaparaV2SimulationResultsScreen extends StatefulWidget {
  const SnaparaV2SimulationResultsScreen({
    this.onBack,
    this.onSaveToVault,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onSaveToVault;

  @override
  State<SnaparaV2SimulationResultsScreen> createState() =>
      _SnaparaV2SimulationResultsScreenState();
}

class _SnaparaV2SimulationResultsScreenState
    extends State<SnaparaV2SimulationResultsScreen> {
  double _splitFraction = 0.5;
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: widget.onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.accentLime,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'AI SIMULATION',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              '12-Week Volumetric Projection',
              style: TextStyle(
                fontSize: 11,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'VERIFIED CHECK-IN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Day 01 Baseline',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: SnaparaTokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        const Text(
                          'AI PROJECTION',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: SnaparaTokens.accentLime,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: SnaparaTokens.accentLime,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Week 12 · Illustrative',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.bgPure,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SnaparaGlassCard(
                padding: EdgeInsets.zero,
                child: SizedBox(
                  height: 250,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final dividerX = constraints.maxWidth * _splitFraction;
                      return GestureDetector(
                        onHorizontalDragUpdate: (details) {
                          setState(() {
                            _splitFraction =
                                (details.localPosition.dx /
                                        constraints.maxWidth)
                                    .clamp(0.15, 0.85);
                          });
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    color: SnaparaTokens.surfaceBase,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.accessibility_new_rounded,
                                      size: 110,
                                      color: SnaparaTokens.textMuted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    color: SnaparaTokens.surfaceElevated,
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.accessibility_new_rounded,
                                      size: 114,
                                      color: SnaparaTokens.accentLime
                                          .withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Positioned(
                              left: dividerX - 1,
                              top: 0,
                              bottom: 0,
                              child: Container(
                                width: 2,
                                color: SnaparaTokens.accentLime,
                              ),
                            ),
                            Positioned(
                              left: dividerX - 16,
                              top: 109,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: SnaparaTokens.accentLime,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.code_rounded,
                                  size: 16,
                                  color: SnaparaTokens.bgPure,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const SnaparaGlassCard(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricPill(label: 'Lean Mass:', value: '+3.8 kg'),
                    ),
                    Expanded(
                      child: _MetricPill(label: 'Symmetry:', value: '+14%'),
                    ),
                    Expanded(
                      child: _MetricPill(label: 'Confidence:', value: '98.2%'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'AI-generated projections are illustrative simulations only—not guaranteed outcomes or medical advice. Remote MirrorSimulationService inference remains consent-gated.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    setState(() => _saved = true);
                    widget.onSaveToVault?.call();
                  },
                  child: Text(
                    _saved ? 'SAVED TO PRIVATE VAULT' : 'SAVE TO PRIVATE VAULT',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: SnaparaTokens.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: SnaparaTokens.accentLime,
          ),
        ),
      ],
    );
  }
}
