import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../snapara_dashboard_screen.dart';

/// Snapara 2.0 — Screen 29: Live Log Stream.
/// Strictly gated behind [kDebugMode]. Monospace log viewer with category
/// filters (ALL, ERRORS, SQLCIPHER, AI SIM, BILLING), pause/clear controls,
/// and log export action.
class SnaparaV2LiveLogStreamScreen extends StatefulWidget {
  const SnaparaV2LiveLogStreamScreen({
    this.onBack,
    this.onExportLogs,
    super.key,
  });

  final VoidCallback? onBack;
  final VoidCallback? onExportLogs;

  @override
  State<SnaparaV2LiveLogStreamScreen> createState() =>
      _SnaparaV2LiveLogStreamScreenState();
}

class _SnaparaV2LiveLogStreamScreenState
    extends State<SnaparaV2LiveLogStreamScreen> {
  static const _filters = ['ALL', 'ERRORS', 'SQLCIPHER', 'AI SIM', 'BILLING'];
  String _selectedFilter = 'ALL';
  bool _paused = false;
  final List<({String category, String line})> _entries = [
    (category: 'SQLCIPHER', line: '[09:41:02] INFO: SQLCipher enclave ready'),
    (
      category: 'SQLCIPHER',
      line: '[09:41:02] INFO: libsodium XChaCha20-Poly1305 initialized',
    ),
    (
      category: 'BILLING',
      line: '[09:41:04] WARN: playRtdnWebhook awaiting Play Console HTTP 204',
    ),
    (
      category: 'AI SIM',
      line: '[09:41:05] INFO: MirrorSimulationService consent-gated',
    ),
    (
      category: 'SQLCIPHER',
      line: '[09:41:07] SUCCESS: Local Vault locked & encrypted',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        backgroundColor: SnaparaTokens.bgPure,
        body: Center(
          child: Text(
            'Live log stream is disabled in release builds.',
            style: TextStyle(color: SnaparaTokens.textMuted),
          ),
        ),
      );
    }

    final visible = _selectedFilter == 'ALL'
        ? _entries
        : _entries.where((e) => e.category == _selectedFilter).toList();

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
              'SYSTEM LOG STREAM',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: SnaparaTokens.textPrimary,
              ),
            ),
            Text(
              'Live Debug Console Output',
              style: TextStyle(fontSize: 11, color: SnaparaTokens.textMuted),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SnaparaGlassCard(
                  padding: const EdgeInsets.all(14),
                  child: visible.isEmpty
                      ? const Center(
                          child: Text(
                            'No log entries for selected filter.',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: SnaparaTokens.textMuted,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => Text(
                            visible[i].line,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              height: 1.4,
                              color: SnaparaTokens.textPrimary,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in _filters)
                    ChoiceChip(
                      label: Text(f),
                      selected: _selectedFilter == f,
                      selectedColor: SnaparaTokens.accentLime,
                      backgroundColor: SnaparaTokens.surfaceCard,
                      side: const BorderSide(
                        color: SnaparaTokens.borderHairline,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _selectedFilter == f
                            ? SnaparaTokens.bgPure
                            : SnaparaTokens.textPrimary,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selectedFilter = f),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SnaparaTokens.textPrimary,
                        side: const BorderSide(
                          color: SnaparaTokens.borderHairline,
                        ),
                      ),
                      onPressed: () => setState(() => _paused = !_paused),
                      icon: Icon(
                        _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _paused ? 'RESUME' : 'PAUSE STREAM',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SnaparaTokens.textPrimary,
                        side: const BorderSide(
                          color: SnaparaTokens.borderHairline,
                        ),
                      ),
                      onPressed: () => setState(_entries.clear),
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text(
                        'CLEAR LOGS',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: SnaparaTokens.accentLime,
                    foregroundColor: SnaparaTokens.bgPure,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: widget.onExportLogs,
                  child: const Text(
                    'EXPORT LOGS',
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
