import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 12: Journey Videos.
/// Filter chips (All, Posture, Mobility, Recovery), featured video card with
/// play state and progress bar, and episode list.
class SnaparaV2JourneyVideosScreen extends StatefulWidget {
  const SnaparaV2JourneyVideosScreen({
    this.onBack,
    super.key,
  });

  final VoidCallback? onBack;

  @override
  State<SnaparaV2JourneyVideosScreen> createState() =>
      _SnaparaV2JourneyVideosScreenState();
}

class _SnaparaV2JourneyVideosScreenState
    extends State<SnaparaV2JourneyVideosScreen> {
  static const _filters = ['All', 'Posture', 'Mobility', 'Recovery'];
  String _selectedFilter = 'All';
  bool _isPlaying = false;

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
              'JOURNEY VIDEOS',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Posture & Mobility Series',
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final filter in _filters)
                    ChoiceChip(
                      label: Text(filter),
                      selected: _selectedFilter == filter,
                      selectedColor: SnaparaTokens.accentLime,
                      backgroundColor: SnaparaTokens.surfaceCard,
                      side: const BorderSide(
                        color: SnaparaTokens.borderHairline,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _selectedFilter == filter
                            ? SnaparaTokens.bgPure
                            : SnaparaTokens.textPrimary,
                      ),
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _selectedFilter = filter),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SnaparaGlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 164,
                      color: SnaparaTokens.surfaceBase,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: SnaparaTokens.bgPure.withValues(
                                  alpha: 0.78,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '18:24 · HD',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: SnaparaTokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: SnaparaTokens.accentLime,
                              foregroundColor: SnaparaTokens.bgPure,
                              minimumSize: const Size(54, 54),
                            ),
                            tooltip: _isPlaying ? 'Pause video' : 'Play video',
                            icon: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 30,
                            ),
                            onPressed: () =>
                                setState(() => _isPlaying = !_isPlaying),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: const LinearProgressIndicator(
                                    value: 0.65,
                                    minHeight: 5,
                                    backgroundColor: SnaparaTokens.surfaceBase,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      SnaparaTokens.accentLime,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                '65%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: SnaparaTokens.accentSoft,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '12-Week Posture & Structural Mastery',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Episode 4 · Spinal Alignment & Biomechanics',
                            style: TextStyle(
                              fontSize: 12,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const _EpisodeCard(
                episodeLabel: 'Episode 1',
                title: 'Circadian Movement & Light',
                duration: '12:15',
                progress: 0.15,
              ),
              const SizedBox(height: 10),
              const _EpisodeCard(
                episodeLabel: 'Episode 2',
                title: 'Metabolic & Recovery Flows',
                duration: '15:40',
                progress: 0.0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EpisodeCard extends StatelessWidget {
  const _EpisodeCard({
    required this.episodeLabel,
    required this.title,
    required this.duration,
    required this.progress,
  });

  final String episodeLabel;
  final String title;
  final String duration;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: SnaparaTokens.surfaceBase,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SnaparaTokens.borderHairline),
            ),
            child: const Icon(
              Icons.play_circle_outline_rounded,
              size: 26,
              color: SnaparaTokens.accentLime,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  episodeLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      duration,
                      style: const TextStyle(
                        fontSize: 11,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          backgroundColor: SnaparaTokens.surfaceBase,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            SnaparaTokens.accentLime,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 10,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
