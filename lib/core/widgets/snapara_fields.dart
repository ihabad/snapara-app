import 'package:material_ui/material_ui.dart';

import '../theme/snapara_tokens.dart';

class SnaparaField extends StatelessWidget {
  const SnaparaField({
    required this.label,
    this.controller,
    this.action,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.search = false,
    this.externalLabel = false,
    this.hintText,
    this.fillColor,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final TextInputAction? action;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool search;
  final bool externalLabel;
  final String? hintText;
  final Color? fillColor;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final borderColor = context.palette.outlineVariant.withValues(alpha: 0.7);
    final outline = OutlineInputBorder(
      borderRadius: SnaparaShape.control,
      borderSide: externalLabel
          ? BorderSide(color: borderColor, width: 1)
          : BorderSide.none,
    );
    final field = TextFormField(
      controller: controller,
      textInputAction: action,
      keyboardType: keyboardType,
      validator: validator,
      obscureText: obscure,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      autocorrect: false,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: context.readingText,
      decoration: InputDecoration(
        labelText: externalLabel ? null : label,
        labelStyle: context.secondaryText,
        hintText: hintText,
        hintStyle: context.secondaryText.copyWith(
          color: context.palette.onSurfaceVariant.withValues(alpha: 0.72),
        ),
        constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: search ? const Icon(Icons.search_rounded, size: 20) : null,
        suffixIcon: suffix,
        filled: true,
        fillColor: fillColor ?? context.palette.surfaceContainer,
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: context.accentInk),
        ),
        errorBorder: outline.copyWith(
          borderSide: BorderSide(color: context.palette.error),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: context.palette.error),
        ),
        errorMaxLines: 3,
      ),
    );
    if (!externalLabel) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: context.secondaryText.copyWith(
            fontWeight: FontWeight.w500,
            color: context.palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: SnaparaSpace.xs + 2),
        field,
      ],
    );
  }
}
