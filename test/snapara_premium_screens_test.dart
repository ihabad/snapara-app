import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_account_vault_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_capture_studio_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_nutrition_habits_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_onboarding_consent_screen.dart';
import 'package:snapara_app/features/premium_showcase/presentation/snapara_paywall_screen.dart';

void main() {
  testWidgets(
    'SnaparaOnboardingConsentScreen requires disclaimer acknowledgement before continue',
    (tester) async {
      var continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: SnaparaOnboardingConsentScreen(
            onContinue: () => continued = true,
          ),
        ),
      );

      expect(find.textContaining('Flashframe Management LLC'), findsOneWidget);

      // Button disabled before consent.
      await tester.tap(find.text('Continue to Capture'));
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // Acknowledge disclaimer checkbox, then continue.
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue to Capture'));
      await tester.pumpAndSettle();
      expect(continued, isTrue);
    },
  );

  testWidgets(
    'SnaparaCaptureStudioScreen switches stages and renders AI simulation disclaimer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaCaptureStudioScreen()),
      );

      expect(find.text('FRAMING GUIDE READY'), findsOneWidget);
      expect(find.textContaining('Flashframe Management LLC'), findsOneWidget);

      await tester.tap(find.text('GENERATING'));
      await tester.pumpAndSettle();
      expect(find.text('GENERATING AI SIMULATION (68%)'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    },
  );

  testWidgets(
    'SnaparaNutritionHabitsScreen separates logged inputs from AI estimates and toggles habits',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaNutritionHabitsScreen()),
      );

      expect(find.text('LOGGED INPUTS'), findsOneWidget);
      expect(find.text('AI NUTRITIONAL ESTIMATES'), findsOneWidget);
      expect(find.textContaining('Flashframe Management LLC'), findsOneWidget);
      expect(find.text('1/2 today • 9-day streak'), findsOneWidget);

      await tester.tap(find.text('Protein check-in logged'));
      await tester.pumpAndSettle();
      expect(find.text('2/2 today • 9-day streak'), findsOneWidget);
    },
  );

  testWidgets(
    'SnaparaPaywallScreen renders grace banner, updates Restore Purchases state, and shows disclaimer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaPaywallScreen()),
      );

      expect(find.textContaining('Billing Grace Period'), findsOneWidget);
      expect(find.textContaining('Flashframe Management LLC'), findsOneWidget);
      expect(find.text('Restore Purchases'), findsOneWidget);

      await tester.tap(find.text('Restore Purchases'));
      await tester.pumpAndSettle();
      expect(find.text('Restore Purchases Checked'), findsOneWidget);
    },
  );

  testWidgets(
    'SnaparaAccountVaultScreen opens OAuth re-auth deletion modal and shows privacy disclaimer',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SnaparaAccountVaultScreen(isOnline: false)),
      );

      expect(find.text('Offline Mode'), findsOneWidget);
      expect(find.textContaining('Flashframe Management LLC'), findsOneWidget);

      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();

      expect(find.text('Re-authenticate to Delete Account'), findsOneWidget);
      expect(
        find.text('Confirm recent OAuth sign-in verification'),
        findsOneWidget,
      );
    },
  );
}
