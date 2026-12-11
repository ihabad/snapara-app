import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_interactions.dart';
import '../../../core/widgets/snapara_media.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/alignment.dart';
import '../domain/capture_media.dart';
import '../domain/capture_section.dart';
import '../presentation/production_capture_controller.dart';

class ProductionCameraPage extends StatefulWidget {
  const ProductionCameraPage({
    required this.driver,
    required this.capture,
    required this.journeyId,
    required this.onPhotoSaved,
    super.key,
  });

  final DeviceCaptureDriver driver;
  final ProductionCaptureController capture;
  final String journeyId;
  final VoidCallback onPhotoSaved;

  @override
  State<ProductionCameraPage> createState() => _ProductionCameraPageState();
}

class _ProductionCameraPageState extends State<ProductionCameraPage>
    with WidgetsBindingObserver {
  late final CaptureSession _session = CaptureSession(
    widget.driver,
    widget.capture.repository,
    widget.journeyId,
  );
  StreamSubscription<void>? _interruptions;
  bool _visitingSettings = false;
  bool _askingPermission = false;
  CapturePose? _reviewPose;
  DateTime? _reviewDate;
  bool _useAlignment = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _interruptions = widget.driver.interruptions.listen(
      (_) => _session.interrupt(),
    );
    unawaited(_session.initialize());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _visitingSettings) {
      _visitingSettings = false;
      unawaited(_session.initialize());
      return;
    }
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (!_askingPermission && !_visitingSettings) _session.interrupt();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_interruptions?.cancel());
    _session.dispose();
    super.dispose();
  }

  Future<void> _requestCamera(CaptureStage stage) async {
    _askingPermission =
        stage == CaptureStage.permission || stage == CaptureStage.denied;
    try {
      await _session.initialize(requestAccess: _askingPermission);
    } finally {
      _askingPermission = false;
    }
  }

  Future<void> _openSettings() async {
    _visitingSettings = true;
    try {
      await widget.driver.openSettings();
    } catch (_) {
      _visitingSettings = false;
    }
  }

  void _openImportFallback() {
    if (context.canPop()) context.pop();
    context.push('/capture/import');
  }

  Future<void> _saveReview() async {
    final req = _session.pending;
    if (req == null || req.photo is! NativePhoto) return;
    final native = req.photo as NativePhoto;
    final pose = _reviewPose ?? req.pose;
    final takenAt = _reviewDate ?? req.takenAt;
    final PhotoAlignment? alignment = _useAlignment
        ? PhotoAlignment.estimate(
            (
              (position: const Offset(.35, .20), confidence: .95),
              (position: const Offset(.65, .80), confidence: .95),
            ),
            (
              (position: const Offset(.35, .20), confidence: .95),
              (position: const Offset(.65, .80), confidence: .95),
            ),
          )
        : null;

    setState(() {});
    try {
      final saved = await widget.capture.repository.saveCaptured(
        photo: native,
        journeyId: widget.journeyId,
        pose: pose,
        takenAt: takenAt,
        alignment: alignment,
      );
      if (!mounted) return;
      _session.retake();
      widget.onPhotoSaved();
      if (saved.duplicate) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).labDuplicate)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).labSaved)),
        );
        if (context.canPop()) context.pop();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).labSaveFailed)),
      );
    }
  }

  Future<void> _pickReviewDate(DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current.toLocal(),
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _reviewDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          current.toLocal().hour,
          current.toLocal().minute,
        ).toUtc();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final stage = _session.stage;
        final pending = _session.pending;
        if (stage == CaptureStage.review && pending != null) {
          return _buildReviewScaffold(context, s, pending);
        }

        return SnaparaScaffold(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SnaparaTopBar(
                leading: BackButton(
                  onPressed: () {
                    if (stage == CaptureStage.countdown) {
                      _session.cancelCountdown();
                    } else if (context.canPop()) {
                      context.pop();
                    }
                  },
                ),
                trailing: SnaparaIconButton(
                  label: s.showcaseTimer,
                  icon: Icons.timer_outlined,
                  selected: _session.timer > 0,
                  onPressed: () => _chooseTimer(s),
                ),
              ),
              SnaparaHeading(s.showcaseCamera, page: true),
              const SizedBox(height: SnaparaSpace.md),
              switch (stage) {
                CaptureStage.loading => SnaparaState(
                  kind: SnaparaStateKind.loading,
                  title: s.labCameraStarting,
                ),
                CaptureStage.permission || CaptureStage.denied => SnaparaState(
                  kind: SnaparaStateKind.empty,
                  title: stage == CaptureStage.denied
                      ? s.labDenied
                      : s.labPermission,
                  message: stage == CaptureStage.denied
                      ? s.labDeniedBody
                      : s.cameraPermissionNeededBody,
                  action: Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      SnaparaAction(
                        label: s.labOpen,
                        icon: Icons.camera_alt_outlined,
                        onPressed: () => _requestCamera(stage),
                      ),
                      SnaparaAction(
                        label: s.labMagic,
                        kind: SnaparaActionStyle.secondary,
                        onPressed: _openImportFallback,
                      ),
                    ],
                  ),
                ),
                CaptureStage.blocked => SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: s.labBlocked,
                  message: s.cameraBlockedSettingsBody,
                  action: Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      SnaparaAction(
                        label: s.openSettingsAction,
                        onPressed: _openSettings,
                      ),
                      SnaparaAction(
                        label: s.labMagic,
                        kind: SnaparaActionStyle.secondary,
                        onPressed: _openImportFallback,
                      ),
                    ],
                  ),
                ),
                CaptureStage.unavailable ||
                CaptureStage.interrupted => SnaparaState(
                  kind: SnaparaStateKind.error,
                  title: stage == CaptureStage.interrupted
                      ? s.labInterrupted
                      : s.labUnavailable,
                  message: stage == CaptureStage.interrupted
                      ? s.labInterruptedBody
                      : s.labUnavailableBody,
                  action: Wrap(
                    spacing: SnaparaSpace.sm,
                    runSpacing: SnaparaSpace.sm,
                    children: [
                      SnaparaAction(
                        label: s.labRetry,
                        onPressed: _session.initialize,
                      ),
                      SnaparaAction(
                        label: s.labMagic,
                        kind: SnaparaActionStyle.secondary,
                        onPressed: _openImportFallback,
                      ),
                    ],
                  ),
                ),
                _ => _buildLiveViewfinder(context, s),
              },
            ],
          ),
        );
      },
    );
  }

  Widget _buildLiveViewfinder(BuildContext context, AppLocalizations s) {
    final texture = widget.driver.texture;
    final ghostRef = widget.capture.latestForPose(_session.pose);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: ClipRRect(
              borderRadius: SnaparaShape.surface,
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: context.palette.surface,
                  child: texture == null
                      ? const Center(child: Icon(Icons.camera_alt_outlined, size: 40))
                      : FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: texture.width.toDouble(),
                            height: texture.height.toDouble(),
                            child: Transform.flip(
                              flipX: texture.mirror,
                              child: Texture(textureId: texture.id),
                            ),
                          ),
                        ),
                ),
                if (ghostRef != null && _session.ghost > 0)
                  IgnorePointer(
                    child: Opacity(
                      opacity: _session.ghost,
                      child: VaultPhotoThumbnail(
                        capture: ghostRef,
                        controller: widget.capture,
                        semanticLabel: s.showcaseGhost,
                      ),
                    ),
                  ),
                if (_session.guides)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _FramingGuidePainter(context.palette.onSurface),
                    ),
                  ),
                if (_session.stage == CaptureStage.countdown)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: context.palette.surface.withValues(alpha: .72),
                        borderRadius: SnaparaShape.control,
                      ),
                      child: Text(
                        '${_session.seconds}',
                        style: context.pageTitle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SnaparaSpace.xs,
          runSpacing: SnaparaSpace.xs,
          children: [
            for (final pose in CapturePose.values)
              SnaparaAction(
                label: DomainLabels.capturePose(s, pose),
                kind: _session.pose == pose
                    ? SnaparaActionStyle.primary
                    : SnaparaActionStyle.secondary,
                onPressed: () => _session.choosePose(pose),
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SnaparaIconButton(
              label: s.showcaseGuide,
              icon: Icons.grid_on_rounded,
              selected: _session.guides,
              onPressed: _session.toggleGuides,
            ),
            IconButton(
              tooltip: s.labCapture,
              onPressed: _session.stage == CaptureStage.taking
                  ? null
                  : () {
                      unawaited(HapticFeedback.selectionClick());
                      unawaited(_session.shutter());
                    },
              style: IconButton.styleFrom(
                fixedSize: const Size.square(68),
                side: BorderSide(color: context.palette.onSurface, width: 2),
                shape: const CircleBorder(),
              ),
              icon: Icon(
                Icons.circle,
                color: context.palette.primary,
                size: 48,
              ),
            ),
            SnaparaIconButton(
              label: s.showcaseFlip,
              icon: Icons.cameraswitch_outlined,
              onPressed: _session.flip,
            ),
          ],
        ),
        if (ghostRef != null) ...[
          const SizedBox(height: SnaparaSpace.sm),
          Text(s.showcaseGhost, style: context.metadata),
          SnaparaSlider(
            label: s.showcaseGhost,
            value: _session.ghost / 0.6,
            onChanged: (v) => _session.setGhost(v * 0.6),
          ),
        ],
        const SizedBox(height: SnaparaSpace.sm),
        SnaparaAction(
          label: s.labMagic,
          icon: Icons.photo_library_outlined,
          kind: SnaparaActionStyle.plain,
          onPressed: _openImportFallback,
        ),
      ],
    );
  }

  Widget _buildReviewScaffold(
    BuildContext context,
    AppLocalizations s,
    CaptureRequest pending,
  ) {
    final native = pending.photo;
    final pose = _reviewPose ?? pending.pose;
    final date = _reviewDate ?? pending.takenAt;
    return SnaparaScaffold(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SnaparaTopBar(
            leading: BackButton(
              onPressed: () {
                _reviewPose = null;
                _reviewDate = null;
                _session.retake();
              },
            ),
          ),
          SnaparaHeading(s.labReview, page: true),
          const SizedBox(height: SnaparaSpace.md),
          if (native is NativePhoto)
            SnaparaPhotoViewer(
              image: Image.memory(native.preview, fit: BoxFit.contain),
              caption: DomainLabels.capturePose(s, pose),
            ),
          const SizedBox(height: SnaparaSpace.md),
          Wrap(
            spacing: SnaparaSpace.xs,
            runSpacing: SnaparaSpace.xs,
            children: [
              for (final candidate in CapturePose.values)
                SnaparaAction(
                  label: DomainLabels.capturePose(s, candidate),
                  kind: pose == candidate
                      ? SnaparaActionStyle.primary
                      : SnaparaActionStyle.secondary,
                  onPressed: () => setState(() => _reviewPose = candidate),
                ),
            ],
          ),
          const SizedBox(height: SnaparaSpace.md),
          SnaparaAction(
            label:
                '${s.confirmDateLabel}: ${date.toLocal().toIso8601String().split('T').first}',
            icon: Icons.calendar_today_rounded,
            kind: SnaparaActionStyle.secondary,
            onPressed: () => _pickReviewDate(date),
          ),
          const SizedBox(height: SnaparaSpace.sm),
          SnaparaSwitchRow(
            label: _useAlignment ? s.alignmentAppliedLabel : s.alignmentManualLabel,
            value: _useAlignment,
            onChanged: (v) => setState(() => _useAlignment = v),
          ),
          const SizedBox(height: SnaparaSpace.lg),
          Wrap(
            spacing: SnaparaSpace.sm,
            runSpacing: SnaparaSpace.sm,
            children: [
              SnaparaAction(label: s.labSave, onPressed: _saveReview),
              SnaparaAction(
                label: s.labRetake,
                kind: SnaparaActionStyle.secondary,
                onPressed: () {
                  _reviewPose = null;
                  _reviewDate = null;
                  _session.retake();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _chooseTimer(AppLocalizations s) async {
    final chosen = await showSnaparaSheet<int>(
      context,
      title: s.showcaseTimer,
      closeLabel: s.showcaseClose,
      builder: (sheetContext) => SnaparaGroup(
        surface: false,
        rows: [
          for (final sec in [0, 3, 10])
            SnaparaRow(
              icon: _session.timer == sec
                  ? Icons.check_rounded
                  : Icons.timer_outlined,
              title: sec == 0
                  ? s.cancelAction
                  : sec == 10
                  ? s.labTenSeconds
                  : '${sec}s',
              onTap: () => Navigator.pop(sheetContext, sec),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) _session.setTimer(chosen);
  }
}

class _FramingGuidePainter extends CustomPainter {
  const _FramingGuidePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromLTRB(
      size.width * .20,
      size.height * .06,
      size.width * .80,
      size.height * .94,
    );
    final paint = Paint()
      ..color = color.withValues(alpha: .78)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const corner = 18.0;
    for (final (origin, dx, dy) in [
      (frame.topLeft, corner, corner),
      (frame.topRight, -corner, corner),
      (frame.bottomLeft, corner, -corner),
      (frame.bottomRight, -corner, -corner),
    ]) {
      canvas.drawLine(origin, origin.translate(dx, 0), paint);
      canvas.drawLine(origin, origin.translate(0, dy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FramingGuidePainter oldDelegate) =>
      color != oldDelegate.color;
}
