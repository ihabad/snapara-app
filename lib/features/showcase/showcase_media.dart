import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/snapara_tokens.dart';
import '../../core/widgets/snapara_components.dart';
import '../../core/widgets/snapara_interactions.dart';
import '../../core/widgets/snapara_scaffold.dart';
import 'showcase_widgets.dart';

class CameraPreview extends StatefulWidget {
  const CameraPreview({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  State<CameraPreview> createState() => _CameraPreviewState();
}

class _CameraPreviewState extends State<CameraPreview> {
  bool _guides = true;
  bool _ghost = false;
  bool _timed = false;

  void _showSettings(BuildContext context) {
    final strings = context.strings;
    showSnaparaSheet<void>(
      context,
      title: strings.showcaseCameraControls,
      closeLabel: strings.showcaseClose,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => Column(
          children: [
            SnaparaSwitchRow(
              label: strings.showcaseGhostGuide,
              value: _ghost,
              onChanged: (value) {
                setState(() => _ghost = value);
                updateSheet(() {});
              },
            ),
            SnaparaDivider(),
            SnaparaRow(
              icon: Icons.camera_alt_outlined,
              title: strings.showcaseManual,
              inset: 0,
              onTap: () {
                Navigator.pop(sheetContext);
                _reviewCapture();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _reviewCapture() {
    final strings = context.strings;
    showSnaparaSheet<void>(
      context,
      title: strings.showcaseSnapshot,
      closeLabel: strings.showcaseClose,
      builder: (context) => Column(
        children: [
          const AspectRatio(
            aspectRatio: .75,
            child: PreviewPhoto(fit: BoxFit.contain),
          ),
          const SizedBox(height: SnaparaSpace.md),
          Text(
            strings.showcasePreviewNotice,
            style: context.secondaryText,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _chooseTimer() async {
    final strings = context.strings;
    final result = await showSnaparaSheet<bool>(
      context,
      title: strings.showcaseTimer,
      closeLabel: strings.showcaseClose,
      builder: (context) => SnaparaGroup(
        surface: false,
        rows: [
          for (final setting in [false, true])
            Semantics(
              selected: setting == _timed,
              child: SnaparaRow(
                icon: setting == _timed
                    ? Icons.check_rounded
                    : Icons.timer_outlined,
                title: setting
                    ? strings.showcaseFiveSeconds
                    : strings.showcaseCameraTimerOff,
                onTap: () => Navigator.pop(context, setting),
              ),
            ),
        ],
      ),
    );
    if (result != null && mounted) setState(() => _timed = result);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final controls = [
      (Icons.timer_outlined, strings.showcaseTimer, _timed, _chooseTimer),
      (
        Icons.grid_3x3_rounded,
        strings.showcaseGuide,
        _guides,
        () => setState(() => _guides = !_guides),
      ),
      (
        Icons.flip_camera_ios_outlined,
        strings.showcaseFlip,
        null,
        context.showSampleFeedback,
      ),
      (
        Icons.photo_library_outlined,
        strings.showcaseImportPhoto,
        null,
        context.showSampleFeedback,
      ),
      (
        Icons.mic_none_rounded,
        strings.showcaseVoice,
        null,
        context.showSampleFeedback,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaTopBar(
          leading: BackButton(onPressed: widget.onBack),
          title: strings.showcaseCamera,
          centerTitle: true,
          trailing: SnaparaIconButton(
            label: strings.showcaseCameraControls,
            icon: Icons.tune_rounded,
            onPressed: () => _showSettings(context),
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: (constraints.maxWidth * 1.29).clamp(264, 500).toDouble(),
            child: ClipRRect(
              borderRadius: SnaparaShape.media,
              child: ColoredBox(
                color: context.palette.surfaceContainer,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const PreviewPhoto(fit: BoxFit.contain),
                    if (_ghost)
                      const Opacity(
                        opacity: .32,
                        child: PreviewPhoto(
                          photo: PreviewPhotoAsset.first,
                          fit: BoxFit.contain,
                          decorative: true,
                        ),
                      ),
                    if (_guides)
                      CustomPaint(
                        painter: _FramingGuide(context.palette.onSurface),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        if (_guides)
          Text(
            strings.showcaseAlign,
            style: context.metadata,
            textAlign: TextAlign.center,
          ),
        _PoseChoices(onOtherPose: context.showSampleFeedback),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: SnaparaSpace.sm,
          children: [
            for (final (icon, label, selected, action) in controls)
              SnaparaIconButton(
                label: label,
                icon: icon,
                selected: selected,
                onPressed: action,
              ),
          ],
        ),
        const SizedBox(height: SnaparaSpace.md),
        Align(
          child: _Shutter(
            label: strings.showcaseSnapshot,
            onCapture: _reviewCapture,
          ),
        ),
      ],
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.label, required this.onCapture});
  final String label;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: () {
      HapticFeedback.selectionClick();
      onCapture();
    },
    style: IconButton.styleFrom(
      fixedSize: const Size.square(68),
      side: BorderSide(color: context.palette.onSurface, width: 2),
      shape: const CircleBorder(),
    ),
    icon: Icon(Icons.circle, color: context.palette.onSurface, size: 48),
  );
}

class _FramingGuide extends CustomPainter {
  const _FramingGuide(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Rect.fromLTRB(
      size.width * .22,
      size.height * .055,
      size.width * .78,
      size.height * .94,
    );
    final stroke = Paint()
      ..color = color.withValues(alpha: .78)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    const corner = 16.0;
    for (final (origin, dx, dy) in [
      (frame.topLeft, corner, corner),
      (frame.topRight, -corner, corner),
      (frame.bottomLeft, corner, -corner),
      (frame.bottomRight, -corner, -corner),
    ]) {
      canvas.drawLine(origin, origin.translate(dx, 0), stroke);
      canvas.drawLine(origin, origin.translate(0, dy), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _FramingGuide oldDelegate) =>
      color != oldDelegate.color;
}

class _PoseChoices extends StatelessWidget {
  const _PoseChoices({required this.onOtherPose});
  final VoidCallback onOtherPose;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final (index, label) in [
          strings.showcaseFront,
          strings.showcaseLeft,
          strings.showcaseRight,
          strings.showcaseBackPose,
        ].indexed)
          Semantics(
            selected: index == 0,
            child: TextButton(
              onPressed: index == 0 ? null : onOtherPose,
              style: TextButton.styleFrom(
                disabledForegroundColor: context.palette.onSurface,
                foregroundColor: context.palette.onSurfaceVariant,
                minimumSize: const Size(48, 48),
                textStyle: const TextStyle(fontSize: 14),
              ),
              child: Text(
                label,
                style: index == 0
                    ? const TextStyle(
                        decoration: TextDecoration.underline,
                        fontWeight: FontWeight.w600,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

enum _Mode { slider, sideBySide, ghost }

class ComparePreview extends StatefulWidget {
  const ComparePreview({required this.onBack, super.key});
  final VoidCallback onBack;

  @override
  State<ComparePreview> createState() => _ComparePreviewState();
}

class _ComparePreviewState extends State<ComparePreview> {
  _Mode _mode = _Mode.slider;
  double _position = .5;
  PreviewPhotoAsset _leading = PreviewPhotoAsset.first;
  PreviewPhotoAsset _trailing = PreviewPhotoAsset.recent;

  void _setPosition(double value) =>
      setState(() => _position = value.clamp(0, 1).toDouble());

  Future<void> _changeDate(bool leading) async {
    final strings = context.strings;
    final selected = await showSnaparaDatePicker(
      context,
      title: strings.showcasePhotoDateChoice,
      closeLabel: strings.showcaseClose,
      dates: [firstPhotoDate, latestPhotoDate],
      current: (leading ? _leading : _trailing).date,
      format: context.fullDate,
    );
    if (!mounted ||
        selected == null ||
        selected == (leading ? _leading : _trailing).date) {
      return;
    }
    setState(() {
      final previousLeading = _leading;
      _leading = _trailing;
      _trailing = previousLeading;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SnaparaTopBar(
          leading: BackButton(onPressed: widget.onBack),
          title: strings.showcaseComparePhotos,
          centerTitle: true,
          trailing: const SizedBox(width: 48),
        ),
        SnaparaSegments<_Mode>(
          choices: {
            _Mode.slider: strings.showcaseSlider,
            _Mode.sideBySide: strings.showcaseSideBySide,
            _Mode.ghost: strings.showcaseGhost,
          },
          value: _mode,
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        Row(
          children: [
            Expanded(
              child: SnaparaAction(
                label: context.photoDate(_leading.date),
                icon: Icons.calendar_today_outlined,
                kind: SnaparaActionStyle.plain,
                onPressed: () => _changeDate(true),
              ),
            ),
            Expanded(
              child: SnaparaAction(
                label: context.photoDate(_trailing.date),
                icon: Icons.calendar_today_outlined,
                kind: SnaparaActionStyle.plain,
                onPressed: () => _changeDate(false),
              ),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: _mode == _Mode.sideBySide
                ? (constraints.maxWidth - 3) / 1.5
                : (constraints.maxWidth * 1.14).clamp(256, 470).toDouble(),
            child: ClipRRect(
              borderRadius: SnaparaShape.media,
              child: ColoredBox(
                color: context.palette.surfaceContainer,
                child: switch (_mode) {
                  _Mode.sideBySide => Row(
                    children: [
                      Expanded(
                        child: PreviewPhoto(
                          photo: _leading,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: PreviewPhoto(
                          photo: _trailing,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ],
                  ),
                  _Mode.ghost => Stack(
                    fit: StackFit.expand,
                    children: [
                      PreviewPhoto(photo: _leading, fit: BoxFit.contain),
                      Opacity(
                        opacity: _position,
                        child: PreviewPhoto(
                          photo: _trailing,
                          fit: BoxFit.contain,
                          decorative: true,
                        ),
                      ),
                    ],
                  ),
                  _Mode.slider => _PhotoReveal(
                    leading: _leading,
                    trailing: _trailing,
                    position: _position,
                    onChanged: _setPosition,
                  ),
                },
              ),
            ),
          ),
        ),
        if (_mode != _Mode.sideBySide)
          Row(
            children: [
              SnaparaIconButton(
                label: strings.showcaseComparisonDecrease,
                icon: Icons.remove_rounded,
                onPressed: _position > 0
                    ? () => _setPosition(_position - .1)
                    : null,
              ),
              Expanded(
                child: SnaparaSlider(
                  label: strings.showcaseComparisonPosition,
                  value: _position,
                  onChanged: _setPosition,
                  format: NumberFormat.percentPattern(context.previewLocale)
                      .format,
                ),
              ),
              SnaparaIconButton(
                label: strings.showcaseComparisonIncrease,
                icon: Icons.add_rounded,
                onPressed: _position < 1
                    ? () => _setPosition(_position + .1)
                    : null,
              ),
            ],
          ),
        const SizedBox(height: SnaparaSpace.sm),
        Text(
          strings.showcaseOriginalComparison,
          style: context.metadata,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: SnaparaSpace.md),
        SnaparaStatus(
          strings.showcaseCompareNotice,
          icon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: SnaparaSpace.xs),
        Text(strings.showcaseCompareHint, style: context.secondaryText),
        _PoseChoices(onOtherPose: context.showSampleFeedback),
      ],
    );
  }
}

class _PhotoReveal extends StatelessWidget {
  const _PhotoReveal({
    required this.leading,
    required this.trailing,
    required this.position,
    required this.onChanged,
  });

  final PreviewPhotoAsset leading;
  final PreviewPhotoAsset trailing;
  final double position;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final rtl = Directionality.of(context) == ui.TextDirection.rtl;
      final width = constraints.maxWidth;
      final imageWidth = math.min(width, constraints.maxHeight * .75);
      final gutter = (width - imageWidth) / 2;
      final edge = gutter + imageWidth * (rtl ? 1 - position : position);

      void move(Offset offset) {
        final fraction = (offset.dx - gutter) / imageWidth;
        onChanged(rtl ? 1 - fraction : fraction);
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (event) => move(event.localPosition),
        onHorizontalDragUpdate: (event) => move(event.localPosition),
        onTapUp: (event) => move(event.localPosition),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PreviewPhoto(photo: trailing, fit: BoxFit.contain),
            ClipRect(
              clipper: _RevealClip(edge, rtl),
              child: PreviewPhoto(photo: leading, fit: BoxFit.contain),
            ),
            Positioned(
              left: edge - 1,
              top: 0,
              bottom: 0,
              child: const ColoredBox(
                color: Colors.white,
                child: SizedBox(width: 2),
              ),
            ),
            Positioned(
              left: edge - 19,
              top: (constraints.maxHeight - 38) / 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.palette.surface,
                  border: Border.all(
                    color: context.palette.onSurface,
                    width: 1.5,
                  ),
                ),
                child: const SizedBox.square(
                  dimension: 38,
                  child: Icon(Icons.swap_horiz_rounded, size: 23),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _RevealClip extends CustomClipper<Rect> {
  const _RevealClip(this.edge, this.rtl);
  final double edge;
  final bool rtl;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(rtl ? edge : 0, 0, rtl ? size.width : edge, size.height);

  @override
  bool shouldReclip(covariant _RevealClip oldClipper) =>
      oldClipper.edge != edge || oldClipper.rtl != rtl;
}
