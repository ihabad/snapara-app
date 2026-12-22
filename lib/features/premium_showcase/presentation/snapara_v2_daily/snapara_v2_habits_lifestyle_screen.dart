import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 10: Habits & Lifestyle.
/// Circadian score ring, streak badge, interactive daily checklist, and
/// recovery readiness curve.
class SnaparaV2HabitsLifestyleScreen extends StatefulWidget {
  const SnaparaV2HabitsLifestyleScreen({
    this.onBack,
    super.key,
  });

  final VoidCallback? onBack;

  @override
  State<SnaparaV2HabitsLifestyleScreen> createState() =>
      _SnaparaV2HabitsLifestyleScreenState();
}

class _SnaparaV2HabitsLifestyleScreenState
    extends State<SnaparaV2HabitsLifestyleScreen> {
  final List<_HabitItem> _habits = [
    _HabitItem(label: 'Morning Sunlight (20 min)', done: true),
    _HabitItem(label: 'Posture Calibration (5 min)', done: true),
    _HabitItem(label: 'Hydration Baseline (3.2L)', done: true),
    _HabitItem(label: 'Evening Mobility Routine', trailing: '10 MIN', done: false),
  ];

  @override
  Widget build(BuildContext context) {
    final completedCount = _habits.where((h) => h.done).length;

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
              'HABITS & LIFESTYLE',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Daily Routine & Circadian Rhythm',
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
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SnaparaGlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          const Text(
                            'CIRCADIAN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(64, 64),
                                  painter: const _MiniRingPainter(
                                    progress: 0.92,
                                  ),
                                ),
                                const Text(
                                  '92%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: SnaparaTokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Optimal sleep & light',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: SnaparaGlassCard(
                      padding: EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Text(
                            'STREAK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                          SizedBox(height: 12),
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 32,
                            color: Colors.deepOrangeAccent,
                          ),
                          SizedBox(height: 8),
                          Text(
                            '14 Days',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'All habits checked',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'DAILY CHECKLIST ($completedCount OF ${_habits.length} DONE)',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: SnaparaTokens.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _habits.length; i++) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _habits[i].done = !_habits[i].done),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _habits[i].done
                            ? SnaparaTokens.accentLime.withValues(alpha: 0.35)
                            : SnaparaTokens.borderHairline,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _habits[i].done
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: _habits[i].done
                              ? SnaparaTokens.accentLime
                              : SnaparaTokens.textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _habits[i].label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                        if (_habits[i].trailing != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            _habits[i].trailing!,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 10),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RECOVERY CURVE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: CustomPaint(
                              painter: _RecoveryCurvePainter(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '88%',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: SnaparaTokens.accentLime,
                              ),
                            ),
                            Text(
                              'Readiness',
                              style: TextStyle(
                                fontSize: 11,
                                color: SnaparaTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitItem {
  _HabitItem({required this.label, required this.done, this.trailing});

  final String label;
  final String? trailing;
  bool done;
}

class _MiniRingPainter extends CustomPainter {
  const _MiniRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 5;

    final track = Paint()
      ..color = SnaparaTokens.surfaceBase
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _RecoveryCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.85)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.15,
        size.width * 0.52,
        size.height * 0.80,
        size.width,
        size.height * 0.18,
      );
    canvas.drawPath(path, paint);
    canvas.drawCircle(
      Offset(size.width, size.height * 0.18),
      4,
      Paint()..color = SnaparaTokens.accentLime,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
