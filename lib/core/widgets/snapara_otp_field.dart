import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';

/// Accessible 6-cell OTP input backed by a single real [TextField] for full
/// OS autofill (`AutofillHints.oneTimeCode`), paste support, and screen-reader
/// compatibility across Light and Dark modes.
class SnaparaOtpField extends StatefulWidget {
  const SnaparaOtpField({
    required this.controller,
    required this.label,
    this.length = 6,
    this.enabled = true,
    this.hasError = false,
    this.onChanged,
    this.onCompleted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final int length;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<SnaparaOtpField> createState() => _SnaparaOtpFieldState();
}

class _SnaparaOtpFieldState extends State<SnaparaOtpField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleVisualChange);
    widget.controller.addListener(_handleVisualChange);
  }

  @override
  void didUpdateWidget(covariant SnaparaOtpField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleVisualChange);
      widget.controller.addListener(_handleVisualChange);
    }
  }

  void _handleVisualChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleVisualChange);
    _focusNode.removeListener(_handleVisualChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;
    final palette = context.palette;
    final focused = _focusNode.hasFocus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: context.secondaryText.copyWith(
            fontWeight: FontWeight.w500,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SnaparaSpace.sm),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled
              ? () {
                  _focusNode.requestFocus();
                  widget.controller.selection = TextSelection.collapsed(
                    offset: widget.controller.text.length,
                  );
                }
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Visual segmented cells
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) const SizedBox(width: SnaparaSpace.sm),
                      Expanded(
                        child: _OtpCell(
                          character: i < code.length ? code[i] : '',
                          isActive:
                              focused &&
                              ((i == code.length) ||
                                  (code.length == widget.length &&
                                      i == widget.length - 1)),
                          hasError: widget.hasError,
                          enabled: widget.enabled,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Real interactive & autofillable TextField layered transparently
              Positioned.fill(
                child: Semantics(
                  label: widget.label,
                  textField: true,
                  child: Opacity(
                    opacity: 0.01,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      autocorrect: false,
                      enableSuggestions: false,
                      enableIMEPersonalizedLearning: false,
                      maxLength: widget.length,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(widget.length),
                      ],
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (value) {
                        widget.onChanged?.call(value);
                        if (value.length == widget.length) {
                          widget.onCompleted?.call(value);
                        }
                      },
                      onSubmitted: (value) {
                        if (value.length == widget.length) {
                          widget.onCompleted?.call(value);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OtpCell extends StatelessWidget {
  const _OtpCell({
    required this.character,
    required this.isActive,
    required this.hasError,
    required this.enabled,
  });

  final String character;
  final bool isActive;
  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = hasError
        ? palette.error
        : isActive
        ? context.accentInk
        : context.hairlineColor;

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 140),
      constraints: const BoxConstraints(minHeight: 54),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: enabled
            ? palette.surfaceContainerLowest
            : palette.surfaceContainerHigh,
        borderRadius: SnaparaShape.control,
        border: Border.all(
          color: borderColor,
          width: isActive || hasError ? 1.5 : 1,
        ),
      ),
      child: Text(
        character,
        style: context.sectionTitle.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: enabled ? palette.onSurface : palette.onSurfaceVariant,
        ),
      ),
    );
  }
}
