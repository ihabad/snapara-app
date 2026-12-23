import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class SnaparaTokens {
  static const bgPure = Color(0xFF000000);
  static const surfaceBase = Color(0xFF0B0F12);
  static const surfaceCard = Color(0xFF121212);
  static const surfaceElevated = Color(0xFF171C20);
  static const accentLime = Color(0xFFB6FF00);
  static const accentSoft = Color(0xFFBBFA65);
  static const textPrimary = Color(0xFFF5F7F8);
  static const textMuted = Color(0xFF9AA4AE);
  static const borderHairline = Color(0x22FFFFFF);
}

class SnaparaGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SnaparaGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: SnaparaTokens.surfaceElevated.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SnaparaTokens.borderHairline),
          ),
          child: child,
        ),
      ),
    );
  }
}

class SnaparaDashboardScreen extends StatefulWidget {
  const SnaparaDashboardScreen({
    this.showPreviewChrome = kDebugMode,
    super.key,
  });

  final bool showPreviewChrome;

  @override
  State<SnaparaDashboardScreen> createState() => _SnaparaDashboardScreenState();
}

class _SnaparaDashboardScreenState extends State<SnaparaDashboardScreen> {
  bool _showSimulation = true;
  bool _vaultLocked = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Snapara',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: SnaparaTokens.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              backgroundColor: SnaparaTokens.surfaceCard,
              side: BorderSide(
                color: _vaultLocked
                    ? SnaparaTokens.accentLime.withValues(alpha: 0.45)
                    : SnaparaTokens.borderHairline,
              ),
              avatar: Icon(
                _vaultLocked ? Icons.lock_outline : Icons.lock_open_outlined,
                size: 16,
                color: SnaparaTokens.accentLime,
              ),
              label: Text(
                _vaultLocked ? 'Vault Locked' : 'Unlocked',
                style: const TextStyle(
                  fontSize: 12,
                  color: SnaparaTokens.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.showPreviewChrome) ...[
            SnaparaGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      const Text(
                        'Visual Preview Mode',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('Logged')),
                          ButtonSegment(value: true, label: Text('Simulated')),
                        ],
                        selected: {_showSimulation},
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return SnaparaTokens.accentLime;
                            }
                            return SnaparaTokens.surfaceCard;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return SnaparaTokens.bgPure;
                            }
                            return SnaparaTokens.textMuted;
                          }),
                        ),
                        onSelectionChanged: (value) {
                          setState(() => _showSimulation = value.first);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 210,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: SnaparaTokens.surfaceBase,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SnaparaTokens.borderHairline),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _showSimulation
                              ? 'AI SIMULATION'
                              : 'VERIFIED CHECK-IN',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            color: SnaparaTokens.accentSoft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '12-Week Trajectory Frame',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: SnaparaTokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'AI-generated simulations and nutritional estimates are illustrative projections only—not guaranteed outcomes or medical advice. Operated by Flashframe Management LLC.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: SnaparaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else ...[
            const SnaparaGlassCard(
              child: Text(
                'AI-generated simulations and nutritional estimates are illustrative projections only—not guaranteed outcomes or medical advice. Operated by Flashframe Management LLC.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: SnaparaTokens.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          SnaparaGlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Local Vault Guard',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: SnaparaTokens.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'SQLCipher + libsodium • Offline-first',
                        style: TextStyle(
                          fontSize: 12,
                          color: SnaparaTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch(
                  value: _vaultLocked,
                  activeThumbColor: SnaparaTokens.bgPure,
                  activeTrackColor: SnaparaTokens.accentLime,
                  onChanged: (v) => setState(() => _vaultLocked = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
