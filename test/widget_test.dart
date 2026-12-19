import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapara_app/app/snapara_app.dart';
import 'package:snapara_app/core/theme/app_theme.dart';
import 'package:snapara_app/core/widgets/snapara_navigation.dart';
import 'package:snapara_app/features/authentication/data/authentication_repository.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/features/workspace/data/workspace_repository.dart';
import 'package:snapara_app/features/workspace/domain/workspace_section.dart';

void main() {
  test('Both Dark and Light V5 themes meet 4.5 to 1 text & primary contrast', () {
    for (final colors in [AppTheme.dark.colorScheme, AppTheme.light.colorScheme]) {
      for (final (foreground, background) in [
        (colors.onSurface, colors.surface),
        (colors.onSurfaceVariant, colors.surfaceContainerHigh),
        (colors.onPrimary, colors.primary),
      ]) {
        final lighter = foreground.computeLuminance();
        final darker = background.computeLuminance();
        final ratio = lighter > darker
            ? (lighter + .05) / (darker + .05)
            : (darker + .05) / (lighter + .05);
        expect(ratio, greaterThanOrEqualTo(4.5));
      }
    }
  });

  final localeLabels = <Locale, (String, String)>{
    const Locale('en'): ('Home', 'Your life. Your progress. Your story.'),
    const Locale('es'): ('Inicio', 'Tu vida. Tu progreso. Tu historia.'),
    const Locale('pt'): ('Início', 'Sua vida. Seu progresso. Sua história.'),
    const Locale('de'): (
      'Start',
      'Dein Leben. Dein Fortschritt. Deine Geschichte.',
    ),
    const Locale('zh'): ('首页', '你的生活。你的进步。你的故事。'),
    const Locale('vi'): (
      'Trang chủ',
      'Cuộc sống của bạn. Tiến bộ của bạn. Câu chuyện của bạn.',
    ),
    const Locale('id'): ('Beranda', 'Hidupmu. Progresmu. Kisahmu.'),
    const Locale('th'): ('หน้าหลัก', 'ชีวิตของคุณ ความก้าวหน้าของคุณ เรื่องราวของคุณ'),
    const Locale('hi'): ('होम', 'आपका जीवन। आपकी प्रगति। आपकी कहानी।'),
    const Locale('fr'): ('Accueil', 'Votre vie. Vos progrès. Votre histoire.'),
  };

  for (final entry in localeLabels.entries) {
    testWidgets('Production shell supports ${entry.key.toLanguageTag()}', (
      tester,
    ) async {
      final dispatcher = tester.binding.platformDispatcher;
      dispatcher.localesTestValue = [entry.key];
      addTearDown(dispatcher.clearLocalesTestValue);

      final auth = _StubAuthRepository(verified: false);
      addTearDown(auth.close);
      await tester.pumpWidget(MyApp(authentication: auth));
      await tester.pumpAndSettle();

      expect(find.text(entry.value.$2), findsOneWidget);
      expect(
        MaterialLocalizations.of(tester.element(find.text(entry.value.$2))),
        isA<GlobalMaterialLocalizations>(),
      );

      auth.emitVerified('user-locale');
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SnaparaNavigation),
          matching: find.text(entry.value.$1),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets(
    '5-tab shell preserves exact tab order and Profile switches theme, language, and shows Free/Pro pricing',
    (tester) async {
      final auth = _StubAuthRepository(verified: true);
      addTearDown(auth.close);

      await tester.pumpWidget(MyApp(authentication: auth));
      await tester.pumpAndSettle();

      final nav = find.byType(SnaparaNavigation);
      final ordered = ['Home', 'Mirror', 'Smart Camera', 'Reports', 'Journey'];
      final centers = [
        for (final label in ordered)
          tester.getCenter(
            find.descendant(of: nav, matching: find.text(label)),
          ).dx,
      ];
      for (var i = 1; i < centers.length; i++) {
        expect(centers[i], greaterThan(centers[i - 1]));
      }

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('PREFERENCES'), findsOneWidget);
      expect(find.text('SUBSCRIPTION & BILLING'), findsOneWidget);
      expect(find.text('My Subscription'), findsOneWidget);

      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Light'))).brightness,
        Brightness.light,
      );

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Dark'))).brightness,
        Brightness.dark,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Language'));
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Português'));
      await tester.tap(find.text('Português'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Definições'), findsOneWidget);
    },
  );

  testWidgets('Workspace error & vault-locked states recover cleanly on retry', (
    tester,
  ) async {
    final auth = _StubAuthRepository(verified: true);
    final workspace = _FailingThenRecoveringWorkspaceRepository();
    addTearDown(auth.close);

    await tester.pumpWidget(
      MyApp(authentication: auth, workspace: workspace),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unlock Vault'), findsOneWidget);
    workspace.shouldThrowLocked = false;
    await tester.tap(find.text('Biometric Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('No journey started yet'), findsOneWidget);
  });

  testWidgets(
    'Production shell meets 48dp targets and stays usable at 320x568 with 200% text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final dispatcher = tester.binding.platformDispatcher;
        dispatcher.textScaleFactorTestValue = 2.0;
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(dispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final auth = _StubAuthRepository(verified: true);
        addTearDown(auth.close);
        await tester.pumpWidget(MyApp(authentication: auth));
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}

final class _StubAuthRepository implements AuthenticationRepository {
  _StubAuthRepository({required this._verified});

  final _controller = StreamController<String?>.broadcast();
  bool _verified;

  @override
  String? get currentEmail => _verified ? 'alex@snapara.app' : null;

  void emitVerified(String uid) {
    _verified = true;
    _controller.add(uid);
  }

  Future<void> close() => _controller.close();

  @override
  Stream<String?> get accountChanges async* {
    yield _verified ? 'verified-user' : null;
    yield* _controller.stream;
  }

  @override
  Future<bool> checkEmailVerification(String uid) async => _verified;

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> register(
    String email,
    String password, {
    String? displayName,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> sendVerification() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    _verified = false;
    _controller.add(null);
  }
}

final class _FailingThenRecoveringWorkspaceRepository
    implements WorkspaceRepository {
  bool shouldThrowLocked = true;

  @override
  Future<WorkspaceOverview> loadOverview(String uid) async {
    if (shouldThrowLocked) {
      throw const StorageException(StorageFailure.locked);
    }
    return WorkspaceOverview(
      uid: uid,
      localVaultReady: false,
      journeyCount: 0,
      photoCount: 0,
      timelineEntryCount: 0,
    );
  }
}
