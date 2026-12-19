import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/snapara_components.dart';
import '../../../core/widgets/snapara_scaffold.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/preferences_controller.dart';

export '../../../core/widgets/snapara_brand_mark.dart' show SnaparaBrandMark;
export 'create_account_page.dart' show CreateAccountPage;
export 'email_verification_page.dart' show VerifyAndStatusPage;
export 'login_page.dart' show LoginPage;
export 'password_recovery_pages.dart'
    show ForgotPasswordPage, NewPasswordPage, PasswordResetVerifyPage;
export 'splash_page.dart' show AuthSplashPage;
export 'welcome_page.dart' show WelcomePage;

/// Legacy-compatible language picker sheet updated to all 10 LTR native-script
/// languages. Screen 03 (`LanguageSelectionPage` at `/language`) is the primary
/// full-screen selector from Welcome and Settings.
Future<void> showSnaparaLanguageSheet(
  BuildContext context,
  PreferencesController preferences,
) async {
  final strings = AppLocalizations.of(context);
  final current = preferences.locale;
  final options = <(Locale?, String)>[
    (null, strings.languageFollowDevice),
    for (final option in AppPreferences.languageOptions)
      (option.locale, option.nativeName),
  ];
  final selected = await showSnaparaSheet<(Locale?,)>(
    context,
    title: strings.languageChooseTitle,
    closeLabel: strings.showcaseClose,
    builder: (sheetContext) => SnaparaGroup(
      surface: false,
      rows: [
        for (final (locale, label) in options)
          Semantics(
            selected: current?.languageCode == locale?.languageCode,
            child: SnaparaRow(
              icon: current?.languageCode == locale?.languageCode
                  ? Icons.check_rounded
                  : Icons.language_rounded,
              title: label,
              onTap: () => Navigator.pop(sheetContext, (locale,)),
            ),
          ),
      ],
    ),
  );
  if (selected != null) {
    await preferences.setLocale(selected.$1);
  }
}
