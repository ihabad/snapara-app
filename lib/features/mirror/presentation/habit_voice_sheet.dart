import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_fields.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_preferences.dart';
import '../domain/mirror_models.dart';

/// Screen 26 — Voice Input sheet with waveform/recording state, active 10-LTR
/// language badge, editable transcription preview, and Cancel/Edit/Confirm.
Future<String?> showHabitVoiceSheet(
  BuildContext context, {
  required HabitVoiceTranscriber transcriber,
  String initialText = '',
  bool startImmediately = false,
}) => showSnaparaSheet<String>(
  context,
  title: AppLocalizations.of(context).mirrorVoiceTitle,
  closeLabel: AppLocalizations.of(context).showcaseClose,
  builder: (sheetContext) => _HabitVoiceSheetBody(
    transcriber: transcriber,
    initialText: initialText,
    startImmediately: startImmediately,
  ),
);

class _HabitVoiceSheetBody extends StatefulWidget {
  const _HabitVoiceSheetBody({
    required this.transcriber,
    required this.initialText,
    required this.startImmediately,
  });

  final HabitVoiceTranscriber transcriber;
  final String initialText;
  final bool startImmediately;

  @override
  State<_HabitVoiceSheetBody> createState() => _HabitVoiceSheetBodyState();
}

class _HabitVoiceSheetBodyState extends State<_HabitVoiceSheetBody> {
  late final TextEditingController _transcriptController = TextEditingController(
    text: widget.initialText,
  );
  final FocusNode _transcriptFocus = FocusNode();
  bool _recording = false;
  bool _unavailableNotice = false;
  int _elapsedSeconds = 0;
  int _waveTick = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.startImmediately) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_beginListening());
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _transcriptController.dispose();
    _transcriptFocus.dispose();
    super.dispose();
  }

  Future<void> _beginListening() async {
    if (_recording) return;
    setState(() {
      _recording = true;
      _unavailableNotice = false;
      _elapsedSeconds = 0;
      _waveTick = 0;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (!mounted || !_recording) return;
      setState(() {
        _waveTick++;
        if (_waveTick % 4 == 0) _elapsedSeconds++;
      });
    });

    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final result = await widget.transcriber.transcribe(localeTag: localeTag);
    if (!mounted) return;
    _stopTimer();
    setState(() {
      _recording = false;
      if (result.kind == VoiceTranscriptOutcomeKind.transcribed &&
          result.transcript.trim().isNotEmpty) {
        final existing = _transcriptController.text.trim();
        final incoming = result.transcript.trim();
        _transcriptController.text = existing.isEmpty
            ? incoming
            : '$existing, $incoming';
      } else if (result.kind == VoiceTranscriptOutcomeKind.unavailable ||
          result.kind == VoiceTranscriptOutcomeKind.denied ||
          result.kind == VoiceTranscriptOutcomeKind.failed) {
        _unavailableNotice = true;
      }
    });
  }

  void _stopListening() {
    _stopTimer();
    if (_recording && mounted) {
      setState(() => _recording = false);
    }
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  String _formatElapsed(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _confirm() {
    final text = _transcriptController.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);
    final languageName = AppPreferences.nativeNameForLocale(locale);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final canConfirm = _transcriptController.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: SnaparaSpace.sm,
          runSpacing: SnaparaSpace.xs,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainerHigh,
                borderRadius: SnaparaShape.pill,
                border: Border.all(color: context.hairlineColor),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SnaparaSpace.md,
                  vertical: SnaparaSpace.xs + 2,
                ),
                child: Text(
                  s.mirrorVoiceLanguageBadge(languageName),
                  style: context.metadata.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ),
            if (_recording)
              Text(
                '${s.mirrorVoiceRecording} ${_formatElapsed(_elapsedSeconds)}',
                style: context.secondaryText.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.accentInk,
                ),
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.lg),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: SnaparaShape.card,
            border: Border.all(color: context.hairlineColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SnaparaSpace.lg),
            child: Column(
              children: [
                _VoiceWaveform(
                  active: _recording,
                  tick: reduceMotion ? 0 : _waveTick,
                ),
                const SizedBox(height: SnaparaSpace.md),
                Text(
                  _recording ? s.mirrorVoiceRecording : s.mirrorVoiceHoldPrompt,
                  textAlign: TextAlign.center,
                  style: context.secondaryText,
                ),
                const SizedBox(height: SnaparaSpace.md),
                Semantics(
                  button: true,
                  label: s.mirrorHabitVoiceHoldAction,
                  hint: s.mirrorHabitVoiceTapHint,
                  child: GestureDetector(
                    onLongPressStart: (_) => unawaited(_beginListening()),
                    onLongPressEnd: (_) => _stopListening(),
                    onTap: () {
                      if (_recording) {
                        _stopListening();
                      } else {
                        unawaited(_beginListening());
                      }
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: _recording
                            ? AppTheme.brandAccent
                            : palette.surfaceContainerHigh,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _recording
                              ? AppTheme.brandAccent
                              : context.hairlineColor,
                        ),
                      ),
                      child: Icon(
                        _recording ? Icons.mic_rounded : Icons.mic_none_rounded,
                        size: 28,
                        color: _recording
                            ? AppTheme.pureBlack
                            : palette.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_unavailableNotice) ...[
          const SizedBox(height: SnaparaSpace.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surfaceContainer,
              borderRadius: SnaparaShape.control,
              border: Border.all(color: context.hairlineColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SnaparaSpace.md),
              child: Text(
                s.mirrorVoiceUnavailableNote,
                style: context.secondaryText,
              ),
            ),
          ),
        ],
        const SizedBox(height: SnaparaSpace.lg),
        Focus(
          focusNode: _transcriptFocus,
          child: SnaparaField(
            label: s.mirrorVoiceTranscriptLabel,
            hintText: s.mirrorVoiceTranscriptHint,
            controller: _transcriptController,
            externalLabel: true,
            keyboardType: TextInputType.multiline,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        SnaparaAction(
          label: s.mirrorVoiceConfirmAction,
          onPressed: canConfirm ? _confirm : null,
        ),
        const SizedBox(height: SnaparaSpace.sm),
        if (context.expandedText) ...[
          SnaparaAction(
            label: s.mirrorVoiceEditAction,
            kind: SnaparaActionStyle.secondary,
            outlined: true,
            onPressed: () => _transcriptFocus.requestFocus(),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaAction(
            label: s.mirrorDurationCancel,
            kind: SnaparaActionStyle.secondary,
            outlined: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: SnaparaAction(
                  label: s.mirrorVoiceEditAction,
                  kind: SnaparaActionStyle.secondary,
                  outlined: true,
                  onPressed: () => _transcriptFocus.requestFocus(),
                ),
              ),
              const SizedBox(width: SnaparaSpace.sm),
              Expanded(
                child: SnaparaAction(
                  label: s.mirrorDurationCancel,
                  kind: SnaparaActionStyle.secondary,
                  outlined: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _VoiceWaveform extends StatelessWidget {
  const _VoiceWaveform({required this.active, required this.tick});

  final bool active;
  final int tick;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const barCount = 15;
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < barCount; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 3.5,
              height: active
                  ? 10 +
                        (math.sin((tick * 0.8) + (i * 0.65)).abs() * 24)
                            .roundToDouble()
                  : 8 + ((i % 3) * 4).toDouble(),
              decoration: BoxDecoration(
                color: active
                    ? (Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.brandAccent
                          : palette.onSurface)
                    : palette.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
