import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import 'snapara_dark_surface.dart';

/// Immutable stage data for an AI-generated body transformation simulation.
class SimulationStage {
  const SimulationStage({
    required this.label,
    required this.horizonLabel,
    required this.summary,
    this.previewWidget,
  });

  final String label;
  final String horizonLabel;
  final String summary;
  final Widget? previewWidget;
}

/// Clean Apple-inspired Simulation Preview screen with reduced-motion support
/// and clear AI-simulation compliance labeling.
class SimulationPreviewScreen extends StatefulWidget {
  const SimulationPreviewScreen({
    required this.stages,
    this.initialIndex = 0,
    super.key,
  }) : assert(stages.length > 0, 'Provide at least one simulation stage.');

  final List<SimulationStage> stages;
  final int initialIndex;

  @override
  State<SimulationPreviewScreen> createState() =>
      _SimulationPreviewScreenState();
}

class _SimulationPreviewScreenState extends State<SimulationPreviewScreen> {
  late int _selectedIndex = widget.initialIndex.clamp(
    0,
    widget.stages.length - 1,
  );

  @override
  Widget build(BuildContext context) {
    final stage = widget.stages[_selectedIndex];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: SnaparaDarkPalette.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SnaparaSpace.pageMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.gutter,
                vertical: SnaparaSpace.lg,
              ),
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: SnaparaDarkPalette.surfaceCard,
                        borderRadius: SnaparaShape.pill,
                        border: Border.all(
                          color: SnaparaDarkPalette.limePrimary.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: const Text(
                        'AI SIMULATION PREVIEW',
                        style: TextStyle(
                          color: SnaparaDarkPalette.limePrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SnaparaSpace.sm),
                const Text(
                  'Visual Horizon',
                  style: TextStyle(
                    color: SnaparaDarkPalette.inkPrimary,
                    fontSize: 34,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaGlassPanel(
                  padding: const EdgeInsets.all(SnaparaSpace.md),
                  child: AspectRatio(
                    aspectRatio: 4 / 5,
                    child: ClipRRect(
                      borderRadius: SnaparaShape.surface,
                      child: ColoredBox(
                        color: SnaparaDarkPalette.surfaceDeep,
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 220),
                          child: KeyedSubtree(
                            key: ValueKey(_selectedIndex),
                            child:
                                stage.previewWidget ??
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      SnaparaSpace.xl,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.auto_awesome_outlined,
                                          size: 28,
                                          color: SnaparaDarkPalette.limeSoft,
                                        ),
                                        const SizedBox(height: SnaparaSpace.md),
                                        Text(
                                          stage.horizonLabel,
                                          style: const TextStyle(
                                            color:
                                                SnaparaDarkPalette.inkPrimary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: SnaparaSpace.xs),
                                        Text(
                                          stage.summary,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color:
                                                SnaparaDarkPalette.inkSecondary,
                                            fontSize: 14,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                SnaparaGlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            stage.horizonLabel,
                            style: const TextStyle(
                              color: SnaparaDarkPalette.inkPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            stage.label,
                            style: const TextStyle(
                              color: SnaparaDarkPalette.limePrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SnaparaSpace.md),
                      Wrap(
                        spacing: SnaparaSpace.sm,
                        runSpacing: SnaparaSpace.sm,
                        children: [
                          for (var i = 0; i < widget.stages.length; i++)
                            ChoiceChip(
                              label: Text(widget.stages[i].label),
                              selected: i == _selectedIndex,
                              onSelected: (_) =>
                                  setState(() => _selectedIndex = i),
                              selectedColor: SnaparaDarkPalette.limePrimary,
                              backgroundColor:
                                  SnaparaDarkPalette.surfaceElevated,
                              labelStyle: TextStyle(
                                color: i == _selectedIndex
                                    ? SnaparaDarkPalette.canvas
                                    : SnaparaDarkPalette.inkPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                              side: BorderSide(
                                color: i == _selectedIndex
                                    ? SnaparaDarkPalette.limePrimary
                                    : SnaparaDarkPalette.hairline,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SnaparaSpace.lg),
                const SnaparaComplianceNotice(
                  message:
                      'AI-generated body transformation simulations are illustrative visual concepts only. They do not represent guaranteed physical outcomes, clinical predictions, or medical advice.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
