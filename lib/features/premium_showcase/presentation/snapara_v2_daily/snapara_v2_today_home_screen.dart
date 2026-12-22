import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 06: Today Home.
/// Calm greeting, quiet "On-Device Only" pill, single lime-green (#B6FF00)
/// "START CHECK-IN · 2 MIN" hero card, glanceable Daily Habits and Fuel
/// Summary tiles, contextual Pro link, and Flashframe attribution.
class SnaparaV2TodayHomeScreen extends StatelessWidget {
  const SnaparaV2TodayHomeScreen({
    this.userName = 'Ihab',
    this.dateLabel = 'Today · Tue, Dec 22',
    this.completedHabits = 6,
    this.totalHabits = 8,
    this.streakDays = 14,
    this.loggedCalories = 1840,
    this.targetCalories = 2420,
    this.onStartCheckIn,
    this.onOpenHabits,
    this.onOpenFuel,
    this.onOpenPro,
    super.key,
  });

  final String userName;
  final String dateLabel;
  final int completedHabits;
  final int totalHabits;
  final int streakDays;
  final int loggedCalories;
  final int targetCalories;
  final VoidCallback? onStartCheckIn;
  final VoidCallback? onOpenHabits;
  final VoidCallback? onOpenFuel;
  final VoidCallback? onOpenPro;

  @override
  Widget build(BuildContext context) {
    final calorieProgress = targetCalories > 0
        ? (loggedCalories / targetCalories).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SnaparaTokens.accentLime.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: SnaparaTokens.accentLime,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Good morning, $userName',
                          style: const TextStyle(
                            fontFamily: '.SF Pro Display',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateLabel,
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
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: SnaparaTokens.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: SnaparaTokens.accentLime.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: SnaparaTokens.accentLime,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'On-Device Only',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.accentSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SnaparaGlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 22,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: SnaparaTokens.accentLime,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.photo_camera_outlined,
                        size: 26,
                        color: SnaparaTokens.bgPure,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 36,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: SnaparaTokens.accentLime,
                          foregroundColor: SnaparaTokens.bgPure,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: onStartCheckIn,
                        child: const Text(
                          'START CHECK-IN · 2 MIN',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "TODAY'S PRIMARY FOCUS",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: SnaparaTokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Complete daily body telemetry scan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onOpenHabits,
                      child: SnaparaGlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: SnaparaTokens.accentSoft,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Daily Habits',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$completedHabits of $totalHabits Done',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SnaparaTokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: SnaparaTokens.surfaceBase,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: SnaparaTokens.borderHairline,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 14,
                                    color: Colors.deepOrangeAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '$streakDays Days',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: SnaparaTokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onOpenFuel,
                      child: SnaparaGlassCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.local_fire_department_outlined,
                              size: 18,
                              color: SnaparaTokens.accentLime,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Fuel Summary',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SnaparaTokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$loggedCalories / $targetCalories kcal',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SnaparaTokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: calorieProgress,
                                minHeight: 6,
                                backgroundColor: SnaparaTokens.surfaceBase,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  SnaparaTokens.accentLime,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenPro,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: SnaparaTokens.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: SnaparaTokens.accentLime.withValues(alpha: 0.32),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Go Pro for unlimited 12-week predictive simulations',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.accentSoft,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: SnaparaTokens.accentLime,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Operated by Flashframe Management LLC.',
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
    );
  }
}
