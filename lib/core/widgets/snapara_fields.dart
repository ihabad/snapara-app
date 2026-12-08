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

  @override
  Widget build(BuildContext context) {
    final outline = OutlineInputBorder(
      borderRadius: SnaparaShape.control,
      borderSide: BorderSide.none,
    );
    return TextFormField(
      controller: controller,
      textInputAction: action,
      keyboardType: keyboardType,
      validator: validator,
      obscureText: obscure,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      autocorrect: false,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: context.readingText,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.secondaryText,
        constraints: const BoxConstraints(minHeight: SnaparaSpace.minTarget),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        prefixIcon: search ? const Icon(Icons.search_rounded, size: 20) : null,
        suffixIcon: suffix,
        filled: true,
        fillColor: context.palette.surfaceContainer,
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: context.palette.onSurfaceVariant),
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
  }
}
