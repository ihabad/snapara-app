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
import '../../authentication/presentation/auth_pages.dart';
import '../../private_storage/domain/private_storage.dart';
import '../../workspace/presentation/localized_domain_labels.dart';
import '../domain/alignment.dart';
import '../domain/capture_media.dart';
import '../domain/capture_section.dart';
import '../presentation/production_capture_controller.dart';

class CaptureEncryptedPill extends StatelessWidget {
  const CaptureEncryptedPill({this.onDarkFrame = false, super.key});

  final bool onDarkFrame;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final bg = onDarkFrame
        ? const Color(0xB8111113)
        : context.palette.surfaceContainerLow;
    final fg = onDarkFrame
        ? const Color(0xFFA1A1AA)
        : context.palette.onSurfaceVariant;
    final border = onDarkFrame
        ? const Color(0x4D38383A)
        : context.palette.outlineVariant.withValues(alpha: 0.7);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 13, color: fg),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                s.captureEncryptedBadge,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: context.metadata.copyWith(color: fg, fontSize: 11.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CaptureArchivePill extends StatelessWidget {
  const CaptureArchivePill({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Semantics(
      button: true,
      child: Material(
        color: context.palette.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: context.palette.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SnaparaSpace.minTarget,
              minWidth: SnaparaSpace.minTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SnaparaSpace.md,
                vertical: SnaparaSpace.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: context.palette.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.captureArchivePill,
                    style: context.secondaryText.copyWith(
                      color: context.palette.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CapturePoseSegmentedBar extends StatelessWidget {
  const CapturePoseSegmentedBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final CapturePose selected;
  final ValueChanged<CapturePose> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    if (context.expandedText) {
      return Wrap(
        spacing: SnaparaSpace.xs,
        runSpacing: SnaparaSpace.xs,
        alignment: WrapAlignment.center,
        children: [
          for (final pose in CapturePose.values)
            _PoseSegmentButton(
              label: DomainLabels.capturePose(s, pose),
              selected: selected == pose,
              onTap: () => onSelected(pose),
              expand: false,
            ),
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: context.palette.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final pose in CapturePose.values)
              Expanded(
                child: _PoseSegmentButton(
                  label: DomainLabels.capturePose(s, pose),
                  selected: selected == pose,
                  onTap: () => onSelected(pose),
                  expand: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PoseSegmentButton extends StatelessWidget {
  const _PoseSegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.expand,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? context.palette.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SnaparaSpace.minTarget,
            minWidth: SnaparaSpace.minTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SnaparaSpace.sm,
              vertical: SnaparaSpace.xs,
            ),
            child: Center(
              widthFactor: expand ? null : 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.secondaryText.copyWith(
                  color: selected
                      ? context.palette.onPrimary
                      : context.palette.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class CaptureTimerSegmentedBar extends StatelessWidget {
  const CaptureTimerSegmentedBar({
    required this.seconds,
    required this.onSelected,
    super.key,
  });

  final int seconds;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: context.palette.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final sec in [0, 3, 10])
                Semantics(
                  button: true,
                  selected: seconds == sec,
                  label: sec == 10 ? s.labTenSeconds : s.captureTimerShort(sec),
                  child: Material(
                    color: seconds == sec
                        ? context.palette.surfaceContainerHighest
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelected(sec),
                      splashFactory: NoSplash.splashFactory,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: SnaparaSpace.minTarget,
                          minWidth: SnaparaSpace.minTarget,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SnaparaSpace.md,
                            vertical: SnaparaSpace.xs,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              s.captureTimerShort(sec),
                              style: context.metadata.copyWith(
                                color: seconds == sec
                                    ? context.palette.onSurface
                                    : context.palette.onSurfaceVariant,
                                fontWeight: seconds == sec
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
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

class CaptureFramingGuidePainter extends CustomPainter {
  const CaptureFramingGuidePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 3x3 rule-of-thirds hairline grid.
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..strokeWidth = 0.85;
    for (final fraction in [1 / 3, 2 / 3]) {
      final dx = size.width * fraction;
      final dy = size.height * fraction;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    // Centered silhouette outline.
    final bodyStroke = Paint()
      ..color = color.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    final bodyFill = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final cx = size.width * 0.5;
    final headCenter = Offset(cx, size.height * 0.27);
    final headRadius = size.width * 0.075;
    canvas.drawCircle(headCenter, headRadius, bodyFill);
    canvas.drawCircle(headCenter, headRadius, bodyStroke);

    final torso = Path()
      ..moveTo(cx - size.width * 0.12, size.height * 0.38)
      ..quadraticBezierTo(
        cx,
        size.height * 0.35,
        cx + size.width * 0.12,
        size.height * 0.38,
      )
      ..lineTo(cx + size.width * 0.15, size.height * 0.62)
      ..lineTo(cx + size.width * 0.10, size.height * 0.62)
      ..lineTo(cx + size.width * 0.09, size.height * 0.48)
      ..lineTo(cx + size.width * 0.07, size.height * 0.80)
      ..lineTo(cx + size.width * 0.015, size.height * 0.80)
      ..lineTo(cx + size.width * 0.015, size.height * 0.58)
      ..lineTo(cx - size.width * 0.015, size.height * 0.58)
      ..lineTo(cx - size.width * 0.015, size.height * 0.80)
      ..lineTo(cx - size.width * 0.07, size.height * 0.80)
      ..lineTo(cx - size.width * 0.09, size.height * 0.48)
      ..lineTo(cx - size.width * 0.10, size.height * 0.62)
      ..lineTo(cx - size.width * 0.15, size.height * 0.62)
      ..close();
    canvas.drawPath(torso, bodyFill);
    canvas.drawPath(torso, bodyStroke);

    // Outer & inner corner framing brackets.
    final frame = Rect.fromLTRB(
      size.width * .09,
      size.height * .07,
      size.width * .91,
      size.height * .93,
    );
    final bracketPaint = Paint()
      ..color = color.withValues(alpha: .65)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const corner = 24.0;
    for (final (origin, dx, dy) in [
      (frame.topLeft, corner, corner),
      (frame.topRight, -corner, corner),
      (frame.bottomLeft, corner, -corner),
      (frame.bottomRight, -corner, -corner),
    ]) {
      canvas.drawLine(origin, origin.translate(dx, 0), bracketPaint);
      canvas.drawLine(origin, origin.translate(0, dy), bracketPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CaptureFramingGuidePainter oldDelegate) =>
      color != oldDelegate.color;
}

class ProductionCameraPage extends StatefulWidget {
  const ProductionCameraPage({
    required this.driver,
    required this.capture,
    required this.journeyId,
    required this.onPhotoSaved,
    this.mode = SmartCameraMode.fullBody,
    this.initialPose = CapturePose.front,
    this.initialTimer = 0,
    this.initialFacing = CameraFacing.rear,
    super.key,
  });

  final DeviceCaptureDriver driver;
  final ProductionCaptureController capture;
  final String journeyId;
  final VoidCallback onPhotoSaved;
  final SmartCameraMode mode;
  final CapturePose initialPose;
  final int initialTimer;
  final CameraFacing initialFacing;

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
  bool _savingReview = false;

  @override
  void initState() {
    super.initState();
    _session.setTimer(widget.initialTimer);
    WidgetsBinding.instance.addObserver(this);
    _interruptions = widget.driver.interruptions.listen(
      (_) => _session.interrupt(),
    );
    unawaited(_initSession());
  }

  Future<void> _initSession() async {
    await _session.initialize();
    _session.choosePose(widget.initialPose);
    if (_session.facing != widget.initialFacing &&
        _session.stage == CaptureStage.preview) {
      await _session.flip();
    }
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
    if (_savingReview) return;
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

    setState(() => _savingReview = true);
    final CapturedPhoto saved;
    try {
      saved = await widget.capture.repository.saveCaptured(
        photo: native,
        journeyId: widget.journeyId,
        pose: pose,
        takenAt: takenAt,
        alignment: alignment,
      );
    } catch (error) {
      debugPrint(
        'SnaparaCapture: save failed (${error is StorageException ? error.failure.name : error.runtimeType})',
      );
      if (!mounted) return;
      setState(() => _savingReview = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).labSaveFailed)),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _savingReview = false;
      _reviewPose = null;
      _reviewDate = null;
      _useAlignment = false;
    });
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
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) router.pop();
      } else {
        unawaited(Navigator.maybeOf(context)?.maybePop());
      }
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
              Wrap(
                spacing: SnaparaSpace.xs,
                runSpacing: SnaparaSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BackButton(
                        onPressed: () {
                          if (stage == CaptureStage.countdown) {
                            _session.cancelCountdown();
                          } else if (context.canPop()) {
                            context.pop();
                          }
                        },
                      ),
                      Flexible(child: SnaparaHeading(s.showcaseCapture)),
                    ],
                  ),
                  Wrap(
                    spacing: SnaparaSpace.xs,
                    runSpacing: SnaparaSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const CaptureEncryptedPill(),
                      CaptureArchivePill(
                        onTap: () => context.push('/capture/archive'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: SnaparaSpace.md),
              if (widget.mode == SmartCameraMode.handsFree ||
                  widget.mode == SmartCameraMode.mirrorSelfie) ...[
                SnaparaStatus(
                  widget.mode == SmartCameraMode.handsFree
                      ? s.cameraHandsFreeReadyHint
                      : s.cameraMirrorSelfieHint,
                  icon: widget.mode == SmartCameraMode.handsFree
                      ? Icons.timer_outlined
                      : Icons.flip_camera_ios_outlined,
                ),
                const SizedBox(height: SnaparaSpace.sm),
              ],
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
        CapturePoseSegmentedBar(
          selected: _session.pose,
          onSelected: _session.choosePose,
        ),
        const SizedBox(height: SnaparaSpace.md),
        CaptureTimerSegmentedBar(
          seconds: _session.timer,
          onSelected: _session.setTimer,
        ),
        const SizedBox(height: SnaparaSpace.md),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: SnaparaShape.surface,
                border: Border.all(
                  color: context.palette.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: ClipRRect(
                borderRadius: SnaparaShape.surface,
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: context.palette.surfaceContainerLowest,
                        child: texture == null
                            ? const SizedBox.expand()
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
                            painter: CaptureFramingGuidePainter(
                              context.palette.onSurface,
                            ),
                          ),
                        ),
                      const PositionedDirectional(
                        top: 10,
                        end: 10,
                        child: CaptureEncryptedPill(onDarkFrame: true),
                      ),
                      if (_session.stage == CaptureStage.countdown)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: context.palette.surface.withValues(
                                alpha: .72,
                              ),
                              borderRadius: SnaparaShape.control,
                            ),
                            child: Text(
                              '${_session.seconds}',
                              style: context.pageTitle,
                            ),
                          ),
                        ),
                      if (ghostRef != null)
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xCC111113),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0x4D38383A),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: SnaparaSlider(
                                label: s.showcaseGhost,
                                value: _session.ghost / 0.6,
                                onChanged: (v) => _session.setGhost(v * 0.6),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.lg),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: SnaparaSpace.sm,
          spacing: SnaparaSpace.sm,
          children: [
            SnaparaAction(
              label: s.labMagic,
              icon: Icons.photo_library_outlined,
              kind: SnaparaActionStyle.secondary,
              outlined: true,
              onPressed: _openImportFallback,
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
                backgroundColor: context.palette.primary,
                side: BorderSide(color: context.palette.primary, width: 2.5),
                shape: const CircleBorder(),
              ),
              icon: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  context.palette.onPrimary,
                  BlendMode.srcIn,
                ),
                child: const SnaparaBrandMark(size: 30),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SnaparaIconButton(
                  label: s.showcaseGuide,
                  icon: Icons.grid_on_rounded,
                  selected: _session.guides,
                  onPressed: _session.toggleGuides,
                ),
                const SizedBox(width: SnaparaSpace.xs),
                SnaparaIconButton(
                  label: s.showcaseFlip,
                  icon: Icons.cameraswitch_outlined,
                  onPressed: _session.flip,
                ),
              ],
            ),
          ],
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
    return PopScope<void>(
      canPop: !_savingReview,
      child: SnaparaScaffold(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SnaparaTopBar(
              leading: BackButton(
                onPressed: _savingReview
                    ? null
                    : () {
                        _reviewPose = null;
                        _reviewDate = null;
                        _useAlignment = false;
                        _session.retake();
                      },
              ),
            ),
            SnaparaHeading(s.labReview, page: true),
            const SizedBox(height: SnaparaSpace.md),
            if (native is NativePhoto)
              SnaparaPhotoViewer(
                image: Image.memory(
                  native.preview,
                  fit: BoxFit.contain,
                  cacheWidth: (MediaQuery.sizeOf(context).width *
                          MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(480, 1280),
                ),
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
                    onPressed: _savingReview
                        ? null
                        : () => setState(() => _reviewPose = candidate),
                  ),
              ],
            ),
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label:
                  '${s.confirmDateLabel}: ${date.toLocal().toIso8601String().split('T').first}',
              icon: Icons.calendar_today_rounded,
              kind: SnaparaActionStyle.secondary,
              onPressed: _savingReview ? null : () => _pickReviewDate(date),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            SnaparaSwitchRow(
              label:
                  _useAlignment ? s.alignmentAppliedLabel : s.alignmentManualLabel,
              value: _useAlignment,
              onChanged: _savingReview
                  ? (_) {}
                  : (v) => setState(() => _useAlignment = v),
            ),
            const SizedBox(height: SnaparaSpace.lg),
            Wrap(
              spacing: SnaparaSpace.sm,
              runSpacing: SnaparaSpace.sm,
              children: [
                SnaparaAction(
                  label: s.labSave,
                  onPressed: _savingReview ? null : _saveReview,
                ),
                SnaparaAction(
                  label: s.labRetake,
                  kind: SnaparaActionStyle.secondary,
                  onPressed: _savingReview
                      ? null
                      : () {
                          _reviewPose = null;
                          _reviewDate = null;
                          _useAlignment = false;
                          _session.retake();
                        },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
