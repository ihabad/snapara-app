import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 26: Internal Debug Console.
/// Strictly gated behind [kDebugMode] so debug toggles, mock entitlements,
/// and override triggers never leak into release builds.
class SnaparaV2DebugConsoleScreen extends StatefulWidget {
  const SnaparaV2DebugConsoleScreen({
    this.onBack,
    this.onReloadApp,
    this.onResetOnboarding,
    this.onClearCache,
    this.onTriggerFailSafeWipe,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onReloadApp;
  final VoidCallback? onResetOnboarding;
  final VoidCallback? onClearCache;
  final VoidCallback? onTriggerFailSafeWipe;

  @override
  State<SnaparaV2DebugConsoleScreen> createState() =>
      _SnaparaV2DebugConsoleScreenState();
}

class _SnaparaV2DebugConsoleScreenState
    extends State<SnaparaV2DebugConsoleScreen> {
  bool _offlineMode = false;
  bool _bypassBiometric = false;
  bool _fakeProEntitlement = false;
  bool _mockAiFailures = false;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const _DebugOnlyBlockedView(title: 'DEVELOPER DEBUG CONSOLE');
    }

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
                  color: SnaparaTokens.textPrimary,
                ),
                onPressed: widget.onBack,
              )
            : null,
        centerTitle: true,
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'DEVELOPER DEBUG CONSOLE',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'INTERNAL DEV BUILD · SANDBOX',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: SnaparaTokens.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _DebugToggleCard(
                      icon: Icons.wifi_off_rounded,
                      label: 'Simulate Offline Mode',
                      value: _offlineMode,
                      onChanged: (v) => setState(() => _offlineMode = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DebugToggleCard(
                      icon: Icons.lock_open_rounded,
                      label: 'Bypass Biometric Lock',
                      value: _bypassBiometric,
                      onChanged: (v) => setState(() => _bypassBiometric = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _DebugToggleCard(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Fake Pro Entitlement',
                      value: _fakeProEntitlement,
                      highlight: _fakeProEntitlement,
                      onChanged: (v) => setState(() => _fakeProEntitlement = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DebugToggleCard(
                      icon: Icons.bug_report_outlined,
                      label: 'Mock AI Failure States',
                      value: _mockAiFailures,
                      onChanged: (v) => setState(() => _mockAiFailures = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SnaparaGlassCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'SYSTEM OVERRIDES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: SnaparaTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _OverrideButton(
                      label: 'Force Initial Onboarding Reset',
                      destructive: false,
                      onPressed: widget.onResetOnboarding,
                    ),
                    const SizedBox(height: 8),
                    _OverrideButton(
                      label: 'Clear Local SQLCipher DB Cache',
                      destructive: true,
                      onPressed: widget.onClearCache,
                    ),
                    const SizedBox(height: 8),
                    _OverrideButton(
                      label: 'Trigger Fail-Safe 5-Attempt Wipe',
                      destructive: true,
                      onPressed: widget.onTriggerFailSafeWipe,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: widget.onReloadApp,
                  child: const Text(
                    'RELOAD APP INSTANCE',
                    style: TextStyle(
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

class _DebugToggleCard extends StatelessWidget {
  const _DebugToggleCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SnaparaTokens.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? SnaparaTokens.accentLime
              : SnaparaTokens.borderHairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: value
                    ? SnaparaTokens.accentLime
                    : SnaparaTokens.textMuted,
              ),
              const Spacer(),
              Switch(
                value: value,
                activeThumbColor: SnaparaTokens.bgPure,
                activeTrackColor: SnaparaTokens.accentLime,
                onChanged: onChanged,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SnaparaTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverrideButton extends StatelessWidget {
  const _OverrideButton({
    required this.label,
    required this.destructive,
    required this.onPressed,
  });

  final String label;
  final bool destructive;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: destructive
              ? Colors.redAccent
              : SnaparaTokens.textPrimary,
          side: BorderSide(
            color: destructive
                ? Colors.redAccent.withValues(alpha: 0.55)
                : SnaparaTokens.borderHairline,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _DebugOnlyBlockedView extends StatelessWidget {
  const _DebugOnlyBlockedView({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SnaparaTokens.bgPure,
      appBar: AppBar(
        backgroundColor: SnaparaTokens.bgPure,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: SnaparaTokens.textPrimary,
          ),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Internal developer diagnostics are disabled in release builds.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: SnaparaTokens.textMuted),
          ),
        ),
      ),
    );
  }
}
