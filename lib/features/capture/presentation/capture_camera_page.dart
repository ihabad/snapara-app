part of 'capture_lab.dart';

class _CameraPage extends StatefulWidget {
  const _CameraPage({
    required this.driver,
    required this.library,
    required this.journey,
  });

  final CaptureDriver driver;
  final CaptureLibrary library;
  final String journey;

  @override
  State<_CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<_CameraPage> with WidgetsBindingObserver {
  late final _camera = CaptureSession(
    widget.driver,
    widget.library,
    widget.journey,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_camera.initialize());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _camera.interrupt();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _camera.save();
    if (!mounted || _camera.stage != CaptureStage.preview) return;
    if (_camera.saved?.duplicate == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.words.labDuplicate)));
    } else if (_camera.saved != null) {
      context.go(CaptureLabScene.today.path, extra: _camera.saved);
    }
  }

  void _back() {
    if (_camera.stage == CaptureStage.countdown) {
      _camera.cancelCountdown();
    } else if (_camera.pending != null) {
      _camera.retake();
    } else {
      context.backToLab();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _camera,
    builder: (context, _) {
      final stage = _camera.stage;
      final review = _camera.pending;
      final s = context.words;
      return PopScope<void>(
        canPop: review == null && stage != CaptureStage.countdown,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && stage != CaptureStage.saving) _back();
        },
        child: _CapturePage(
          title: review != null ? s.labReview : s.showcaseCamera,
          onBack: stage == CaptureStage.saving ? null : _back,
          trailing: stage == CaptureStage.preview
              ? SnaparaIconButton(
                  label: s.showcaseCameraControls,
                  icon: Icons.tune_rounded,
                  onPressed: _openControls,
                )
              : null,
          body: LayoutBuilder(
            builder: (context, limits) {
              if (review != null) {
                return _review(context, review, limits.maxHeight);
              }
              return switch (stage) {
                CaptureStage.preview ||
                CaptureStage.countdown ||
                CaptureStage.taking => _viewfinder(context, limits.maxHeight),
                _ => _status(context),
              };
            },
          ),
        ),
      );
    },
  );

  Widget _viewfinder(BuildContext context, double height) {
    final s = context.words;
    final ready = _camera.stage == CaptureStage.preview;
    final counting = _camera.stage == CaptureStage.countdown;
    final poses = context.poseLabels;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Viewfinder(
            photo: _camera.preview,
            height: math.max(190, height - (context.expandedText ? 192 : 174)),
            guides: _camera.guides,
            ghost: _camera.ghost,
            countdown: counting ? _camera.seconds : null,
          ),
          const SizedBox(height: SnaparaSpace.sm),
          if (ready)
            LayoutBuilder(
              builder: (context, space) =>
                  context.expandedText || space.maxWidth < 340
                  ? SnaparaAction(
                      label: '${s.labPose} · ${poses[_camera.pose]}',
                      kind: SnaparaActionStyle.secondary,
                      onPressed: _openPoses,
                    )
                  : SnaparaSegments(
                      choices: poses,
                      value: _camera.pose,
                      onChanged: _camera.choosePose,
                    ),
            )
          else
            Text(
              counting ? poses[_camera.pose]! : s.labPreparingCapture,
              textAlign: TextAlign.center,
              style: context.secondaryText,
            ),
          const SizedBox(height: SnaparaSpace.md),
          if (counting)
            Center(
              child: SnaparaAction(
                onPressed: _camera.cancelCountdown,
                label: s.labCancelTimer,
                icon: Icons.stop_rounded,
                kind: SnaparaActionStyle.secondary,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: SnaparaIconButton(
                      label: _camera.facing == CameraFacing.front
                          ? s.labRearLens
                          : s.labFrontLens,
                      icon: Icons.flip_camera_ios_outlined,
                      onPressed: ready ? _camera.flip : null,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: s.showcaseSnapshot,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(68),
                    side: BorderSide(
                      color: context.palette.onSurface,
                      width: 2,
                    ),
                    shape: const CircleBorder(),
                  ),
                  icon: Icon(
                    Icons.circle,
                    size: 48,
                    color: context.palette.onSurface,
                  ),
                  onPressed: ready
                      ? () {
                          unawaited(HapticFeedback.selectionClick());
                          unawaited(_camera.shutter());
                        }
                      : null,
                ),
                Expanded(
                  child: Center(
                    child: SnaparaIconButton(
                      label: s.showcaseGuide,
                      icon: Icons.grid_3x3_rounded,
                      selected: _camera.guides,
                      onPressed: ready ? _camera.toggleGuides : null,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context, CaptureRequest review, double height) {
    final s = context.words;
    final saving = _camera.stage == CaptureStage.saving;
    final failed = _camera.stage == CaptureStage.failed;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Viewfinder(
            photo: review.photo,
            height: math.max(
              190,
              height - (failed || context.expandedText ? 236 : 162),
            ),
          ),
          const SizedBox(height: SnaparaSpace.md),
          Text(
            '${s.labPose} · ${context.poseLabels[review.pose]}',
            style: context.metadata,
          ),
          if (failed) ...[
            const SizedBox(height: SnaparaSpace.sm),
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SnaparaHeading(s.labSaveFailed),
                  Text(s.labSaveFailedBody, style: context.secondaryText),
                ],
              ),
            ),
          ],
          if (saving) ...[
            const SizedBox(height: SnaparaSpace.md),
            Semantics(
              liveRegion: true,
              child: Text(s.labSavingPhoto, style: context.readingText),
            ),
            const SizedBox(height: SnaparaSpace.sm),
            LinearProgressIndicator(
              value: MediaQuery.disableAnimationsOf(context) ? 0 : null,
              semanticsLabel: s.labSavingPhoto,
            ),
          ] else ...[
            const SizedBox(height: SnaparaSpace.md),
            SnaparaAction(
              label: failed ? s.labRetrySave : s.labSave,
              onPressed: _save,
            ),
            SnaparaAction(
              label: s.labRetake,
              onPressed: _camera.retake,
              kind: SnaparaActionStyle.plain,
            ),
          ],
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final s = context.words;
    final stage = _camera.stage;
    final (icon, title, message) = switch (stage) {
      CaptureStage.permission => (
        Icons.camera_alt_outlined,
        s.labPermission,
        s.labPermissionBody,
      ),
      CaptureStage.denied => (
        Icons.no_photography_outlined,
        s.labDenied,
        s.labDeniedBody,
      ),
      CaptureStage.blocked => (
        Icons.lock_outline_rounded,
        s.labBlocked,
        s.labBlockedBody,
      ),
      CaptureStage.unavailable => (
        Icons.videocam_off_outlined,
        s.labUnavailable,
        s.labUnavailableBody,
      ),
      CaptureStage.interrupted => (
        Icons.pause_circle_outline,
        s.labInterrupted,
        s.labInterruptedBody,
      ),
      CaptureStage.failed => (
        Icons.broken_image_outlined,
        s.labTakeFailed,
        null,
      ),
      _ => (Icons.camera_alt_outlined, s.labCameraStarting, null),
    };
    return _CaptureStatus(
      icon: icon,
      title: title,
      message: message,
      loading: stage == CaptureStage.loading,
      action: switch (stage) {
        CaptureStage.loading => null,
        CaptureStage.blocked => SnaparaAction(
          label: s.showcaseBack,
          onPressed: context.backToLab,
          kind: SnaparaActionStyle.secondary,
        ),
        _ => SnaparaAction(
          label:
              stage == CaptureStage.permission ||
                  stage == CaptureStage.interrupted
              ? s.labOpen
              : s.labRetry,
          onPressed: () => _camera.initialize(
            requestAccess:
                stage == CaptureStage.permission ||
                stage == CaptureStage.denied,
          ),
        ),
      },
      secondary: stage == CaptureStage.unavailable
          ? SnaparaAction(
              label: s.labMagic,
              kind: SnaparaActionStyle.plain,
              onPressed: () => context.push<void>(
                CaptureLabScene.intake.path,
                extra: _camera.pose,
              ),
            )
          : null,
    );
  }

  void _openPoses() {
    final s = context.words;
    unawaited(
      showSnaparaSheet<void>(
        context,
        title: s.labPose,
        closeLabel: s.showcaseClose,
        builder: (context) => SnaparaSegments(
          choices: context.poseLabels,
          value: _camera.pose,
          onChanged: (pose) {
            _camera.choosePose(pose);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  void _openControls() {
    final s = context.words;
    unawaited(
      showSnaparaSheet<void>(
        context,
        title: s.showcaseCameraControls,
        closeLabel: s.showcaseClose,
        builder: (context) => ListenableBuilder(
          listenable: _camera,
          builder: (context, _) {
            final percent = NumberFormat.percentPattern(
              Localizations.localeOf(context).toString(),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SnaparaHeading(s.showcaseTimer),
                const SizedBox(height: SnaparaSpace.sm),
                SnaparaSegments(
                  choices: {
                    0: s.showcaseCameraTimerOff,
                    5: s.showcaseFiveSeconds,
                    10: s.labTenSeconds,
                  },
                  value: _camera.timer,
                  onChanged: _camera.setTimer,
                ),
                const SizedBox(height: SnaparaSpace.lg),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: SnaparaSpace.sm,
                  children: [
                    SnaparaHeading(s.showcaseGhostGuide),
                    Text(
                      percent.format(_camera.ghost),
                      style: context.readingText,
                    ),
                  ],
                ),
                SnaparaSlider(
                  label: s.showcaseGhostGuide,
                  value: _camera.ghost / .6,
                  format: (value) => percent.format(value * .6),
                  onChanged: (value) =>
                      _camera.setGhost((value * 6).round() / 10),
                ),
                SnaparaSwitchRow(
                  label: s.showcaseGuide,
                  value: _camera.guides,
                  onChanged: (_) => _camera.toggleGuides(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.photo,
    required this.height,
    this.guides = false,
    this.ghost = 0,
    this.countdown,
  });

  final SamplePhoto photo;
  final double height;
  final bool guides;
  final double ghost;
  final int? countdown;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      // Both bundled frames are 768 × 1024. Fit the grid inside the image rectangle.
      final size = applyBoxFit(
        BoxFit.contain,
        const Size(768, 1024),
        Size(limits.maxWidth, height),
      ).destination;
      return SizedBox(
        height: size.height,
        child: Center(
          child: SizedBox.fromSize(
            key: const Key('viewfinder-image-bounds'),
            size: size,
            child: ClipRRect(
              borderRadius: SnaparaShape.media,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    photo.asset,
                    fit: BoxFit.contain,
                    semanticLabel: context.words.showcaseSamplePhoto,
                  ),
                  if (ghost > 0)
                    Opacity(
                      opacity: ghost,
                      child: Image.asset(
                        SamplePhoto.first.asset,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  if (guides)
                    const IgnorePointer(
                      child: CustomPaint(
                        key: Key('viewfinder-grid'),
                        painter: _Grid(),
                      ),
                    ),
                  if (countdown != null)
                    Center(
                      child: Semantics(
                        liveRegion: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.palette.surface.withValues(
                              alpha: .8,
                            ),
                            borderRadius: SnaparaShape.control,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatDecimal(countdown!),
                              style: context.pageTitle.copyWith(
                                fontSize: context.expandedText ? 62 : 88,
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
        ),
      );
    },
  );
}

class _Grid extends CustomPainter {
  const _Grid();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0x66f5f5f7)
      ..strokeWidth = 1;
    for (final step in [1 / 3, 2 / 3]) {
      canvas.drawLine(
        Offset(size.width * step, 0),
        Offset(size.width * step, size.height),
        ink,
      );
      canvas.drawLine(
        Offset(0, size.height * step),
        Offset(size.width, size.height * step),
        ink,
      );
    }
    ink
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xccf5f5f7)
      ..strokeWidth = 1.5;
    for (final y in [.07, .93]) {
      for (final x in [.21, .79]) {
        final corner = Offset(size.width * x, size.height * y);
        canvas.drawLine(corner, corner + Offset(x < .5 ? 15 : -15, 0), ink);
        canvas.drawLine(corner, corner + Offset(0, y < .5 ? 15 : -15), ink);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Grid oldDelegate) => false;
}
