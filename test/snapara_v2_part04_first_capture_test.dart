import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/core/widgets/snapara_brand_mark.dart';
import 'package:snapara_app/features/snapara_v2/domain/snapara_v2_shell.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_camera_permission_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_capture_preview_proof_seal_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_empty_mirror_screen.dart';
import 'package:snapara_app/features/snapara_v2/presentation/v2_smart_capture_screen.dart';
import 'package:snapara_app/l10n/generated/app_localizations.dart';

void main() {
  group('Snapara 2.0 Part 04 — First Capture (Screens 13–16)', () {
    testWidgets(
      'Screens 13–16 render, toggle framing modes, enforce permission fallback, and display honest Proof Seal copy',
      (tester) async {
        String? capturedFraming;

        final router = GoRouter(
          initialLocation: SnaparaV2Routes.emptyMirror,
          routes: [
            GoRoute(
              path: SnaparaV2Routes.emptyMirror,
              builder: (context, state) => const V2EmptyMirrorScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.cameraPermission,
              builder: (context, state) => const V2CameraPermissionScreen(),
            ),
            GoRoute(
              path: SnaparaV2Routes.smartCapture,
              builder: (context, state) => V2SmartCaptureScreen(
                onCapture: (mode) {
                  capturedFraming = mode;
                  context.go(SnaparaV2Routes.capturePreviewProofSeal);
                },
              ),
            ),
            GoRoute(
              path: SnaparaV2Routes.capturePreviewProofSeal,
              builder: (context, state) => V2CapturePreviewProofSealScreen(
                framingLabel: capturedFraming,
              ),
            ),
            GoRoute(
              path: SnaparaV2Routes.magicImport,
              builder: (context, state) =>
                  const Scaffold(body: Text('Magic Import Stub')),
            ),
            GoRoute(
              path: SnaparaV2Routes.demoTour,
              builder: (context, state) =>
                  const Scaffold(body: Text('Demo Tour Stub')),
            ),
            GoRoute(
              path: '/today',
              builder: (context, state) =>
                  const Scaffold(body: Text('Today Stub')),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await tester.pumpAndSettle();

        // Screen 13 — Empty Mirror + 5-tab shell
        expect(find.byType(SnaparaBrandMark), findsOneWidget);
        expect(find.text('SNAPARA'), findsOneWidget);
        expect(find.text('Your archive starts here.'), findsOneWidget);
        expect(
          find.text('Your first chapter\nbegins with one photo.'),
          findsOneWidget,
        );
        expect(find.text('Add first photo'), findsOneWidget);
        expect(find.text('Import history'), findsOneWidget);
        expect(find.text('Explore demo archive'), findsOneWidget);
        expect(find.text('Mirror'), findsNWidgets(2));
        expect(find.text('Capture'), findsOneWidget);
        expect(find.text('Chapters'), findsOneWidget);
        expect(find.text('Intelligence'), findsOneWidget);
        expect(find.text('Me'), findsOneWidget);

        await tester.ensureVisible(find.text('Add first photo'));
        await tester.tap(find.text('Add first photo'));
        await tester.pumpAndSettle();

        // Screen 14 — Camera Permission
        expect(find.text('Camera access'), findsOneWidget);
        expect(find.text('Guided captures need your camera.'), findsOneWidget);
        expect(find.text('Pose and framing guidance'), findsOneWidget);
        expect(find.text('Lighting and distance feedback'), findsOneWidget);
        expect(find.text('Previous photo ghost overlay'), findsOneWidget);
        expect(
          find.text('Photos stay on your device unless you choose to share.'),
          findsOneWidget,
        );
        expect(find.text('Import instead'), findsOneWidget);
        expect(find.text('Not now'), findsOneWidget);

        await tester.tap(find.text('Allow camera'));
        await tester.pumpAndSettle();

        // Screen 15 — Smart Capture
        expect(find.text('Front'), findsOneWidget);
        expect(find.text('Side'), findsOneWidget);
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('Lighting Good'), findsOneWidget);
        expect(find.text('Pose Aligned'), findsOneWidget);
        expect(find.text('Distance Good'), findsOneWidget);
        expect(find.text('Match your previous framing'), findsOneWidget);

        // Toggle framing to Side and capture.
        await tester.tap(find.text('Side'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Capture'));
        await tester.pumpAndSettle();
        expect(capturedFraming, 'Side');

        // Screen 16 — Capture Preview and Proof Seal
        expect(find.text('Review capture'), findsOneWidget);
        expect(find.text('23 Dec 2026'), findsOneWidget);
        expect(find.text('Side'), findsOneWidget);
        expect(find.text('Lighting'), findsOneWidget);
        expect(find.text('Framing'), findsOneWidget);
        expect(find.text('Pose'), findsOneWidget);
        expect(find.text('Distance'), findsOneWidget);
        expect(find.text('Proof Seal'), findsOneWidget);
        expect(find.text('Verified'), findsOneWidget);
        expect(find.text('Originals preserved'), findsOneWidget);
        expect(
          find.text('Proof Seal shows the file has not changed since recording.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Save to Archive'));
        await tester.pumpAndSettle();
        expect(find.text('Today Stub'), findsOneWidget);
      },
    );
  });
}
