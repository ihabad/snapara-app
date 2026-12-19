import 'package:material_ui/material_ui.dart';

import '../../../core/theme/snapara_tokens.dart';
import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/account_boundary.dart';
import 'authentication_controller.dart';

abstract final class AuthValidators {
  static final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final letterPattern = RegExp(r'\p{L}', unicode: true);
  static final digitOrSymbolPattern = RegExp(r'[\d\W_]');

  static bool hasMinLength(String value) => value.length >= 8;
  static bool hasLetter(String value) => letterPattern.hasMatch(value);
  static bool hasDigitOrSymbol(String value) =>
      digitOrSymbolPattern.hasMatch(value);

  static String? validateName(String? input, AppLocalizations s) {
    if ((input ?? '').trim().isEmpty) return s.authNameRequired;
    return null;
  }

  static String? validateEmail(String? input, AppLocalizations s) {
    final trimmed = (input ?? '').trim();
    if (!emailPattern.hasMatch(trimmed)) return s.authEmailRequired;
    return null;
  }

  static String? validateNewPassword(String? input, AppLocalizations s) {
    final value = input ?? '';
    if (value.isEmpty) return s.authPasswordRequired;
    if (!hasMinLength(value) || !hasLetter(value) || !hasDigitOrSymbol(value)) {
      return s.authWeakPassword;
    }
    return null;
  }
}

String? mapAuthNoticeText(AppLocalizations s, AuthenticationController auth) {
  return switch (auth.notice) {
    AuthenticationNotice.none => null,
    AuthenticationNotice.verificationSent => s.authVerificationSent,
    AuthenticationNotice.passwordResetSent => s.authResetLinkSent,
    AuthenticationNotice.passwordResetCompleted => s.authPasswordResetComplete,
    AuthenticationNotice.failed => switch (auth.failureReason) {
      AuthFailureReason.invalidCredentials => s.authInvalidCredentials,
      AuthFailureReason.emailInUse => s.authEmailInUse,
      AuthFailureReason.weakPassword => s.authWeakPassword,
      AuthFailureReason.invalidCode => s.authCodeInvalid,
      AuthFailureReason.codeExpired => s.authCodeExpired,
      AuthFailureReason.tooManyRequests => s.authTooManyRequests,
      AuthFailureReason.network => s.authNetworkError,
      AuthFailureReason.providerUnavailable => s.authProviderUnavailable,
      _ => s.authRequestFailed,
    },
  };
}

class AuthCardSurface extends StatelessWidget {
  const AuthCardSurface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.palette.surfaceContainerLow,
      borderRadius: SnaparaShape.card,
      border: Border.all(color: context.hairlineColor),
      boxShadow: context.subtleCardShadow,
    ),
    child: Padding(
      padding: const EdgeInsets.all(SnaparaSpace.xl),
      child: child,
    ),
  );
}

class AuthInlineBanner extends StatelessWidget {
  const AuthInlineBanner({
    required this.message,
    this.isError = false,
    this.isSuccess = false,
    super.key,
  });

  final String message;
  final bool isError;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = isError
        ? palette.error
        : isSuccess
        ? context.successInk
        : palette.onSurfaceVariant;
    final icon = isError
        ? Icons.error_outline_rounded
        : isSuccess
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isError
              ? palette.error.withValues(alpha: context.isDark ? 0.14 : 0.08)
              : isSuccess
              ? context.successInk.withValues(
                  alpha: context.isDark ? 0.14 : 0.08,
                )
              : palette.surfaceContainerLowest,
          borderRadius: SnaparaShape.control,
          border: Border.all(
            color: isError
                ? palette.error.withValues(alpha: 0.45)
                : isSuccess
                ? context.successInk.withValues(alpha: 0.45)
                : context.hairlineColor,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaSpace.md + 2,
            vertical: SnaparaSpace.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 1),
                child: Icon(icon, size: 17, color: accent),
              ),
              const SizedBox(width: SnaparaSpace.md),
              Expanded(
                child: Text(
                  message,
                  style: context.secondaryText.copyWith(
                    color: isError ? palette.error : palette.onSurface,
                    fontSize: 13.5,
                    height: 1.4,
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

class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: SnaparaDivider()),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: SnaparaSpace.md),
        child: Text(
          label,
          style: context.metadata.copyWith(
            color: context.palette.onSurfaceVariant,
          ),
        ),
      ),
      const Expanded(child: SnaparaDivider()),
    ],
  );
}

class AuthLinkButton extends StatelessWidget {
  const AuthLinkButton({
    required this.label,
    required this.onTap,
    this.color,
    this.underlined = false,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final bool underlined;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? context.accentInk;
    return InkWell(
      onTap: onTap,
      borderRadius: SnaparaShape.media,
      splashFactory: NoSplash.splashFactory,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SnaparaSpace.minTarget,
          minWidth: SnaparaSpace.minTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SnaparaSpace.xs,
            vertical: SnaparaSpace.sm,
          ),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: context.secondaryText.copyWith(
                color: onTap == null
                    ? context.palette.onSurfaceVariant
                    : effectiveColor,
                fontWeight: FontWeight.w600,
                decoration: underlined ? TextDecoration.underline : null,
                decorationColor: effectiveColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAuthLegalSheet(
  BuildContext context, {
  required String title,
  required String body,
}) {
  final s = AppLocalizations.of(context);
  return showSnaparaSheet<void>(
    context,
    title: title,
    closeLabel: s.showcaseClose,
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.only(top: SnaparaSpace.sm),
      child: Text(body, style: sheetCtx.readingText),
    ),
  );
}
