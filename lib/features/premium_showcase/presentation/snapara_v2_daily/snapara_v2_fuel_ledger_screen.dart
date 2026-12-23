import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 09: Fuel Ledger.
/// Minimal circular calorie ring, Protein/Carbs/Fat summary line, single
/// lime-green "SCAN OR LOG MEAL" CTA, and clean recent meal rows.
class SnaparaV2FuelLedgerScreen extends StatelessWidget {
  const SnaparaV2FuelLedgerScreen({
    this.loggedCalories = 1840,
    this.targetCalories = 2420,
    this.proteinGrams = 145,
    this.carbsGrams = 180,
    this.fatGrams = 65,
    this.onBack,
    this.onScanOrLogMeal,
    super.key,
  });

  final int loggedCalories;
  final int targetCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final VoidCallback? onBack;
  final VoidCallback? onScanOrLogMeal;

  @override
  Widget build(BuildContext context) {
    final remaining = math.max(0, targetCalories - loggedCalories);
    final progress = targetCalories > 0
        ? (loggedCalories / targetCalories).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        leading: onBack != null
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: SnaparaTokens.accentLime,
                ),
                onPressed: onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FUEL LEDGER',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Today',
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
              Center(
                child: SizedBox(
                  width: 196,
                  height: 196,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(196, 196),
                        painter: _CalorieRingPainter(progress: progress),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatInt(loggedCalories),
                            style: const TextStyle(
                              fontFamily: '.SF Pro Display',
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                          Text(
                            '/ ${_formatInt(targetCalories)} kcal',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$remaining kcal remaining',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SnaparaTokens.accentSoft,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: SnaparaTokens.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SnaparaTokens.borderHairline),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Protein: ${proteinGrams}g',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    Text(
                      'Carbs: ${carbsGrams}g',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    Text(
                      'Fat: ${fatGrams}g',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onScanOrLogMeal,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text(
                    'SCAN OR LOG MEAL',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const _MealRow(
                icon: Icons.eco_outlined,
                title: 'Avocado Toast',
                subtitle: '420 kcal · Logged',
              ),
              const SizedBox(height: 10),
              const _MealRow(
                icon: Icons.rice_bowl_outlined,
                title: 'Grilled Chicken Bowl',
                subtitle: '680 kcal · Logged',
              ),
              const SizedBox(height: 14),
              const Text(
                'Nutritional estimates are illustrative only—not medical advice. Operated by Flashframe Management LLC.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatInt(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SnaparaGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: SnaparaTokens.surfaceBase,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SnaparaTokens.borderHairline),
            ),
            child: Icon(icon, size: 20, color: SnaparaTokens.accentLime),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SnaparaTokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SnaparaTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: SnaparaTokens.textMuted,
          ),
        ],
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;

    final trackPaint = Paint()
      ..color = SnaparaTokens.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = SnaparaTokens.accentLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
