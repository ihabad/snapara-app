import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/snapara_app.dart';
import 'features/authentication/data/app_check_bootstrap.dart';
import 'features/authentication/data/firebase_authentication_repository.dart';
import 'features/authentication/data/firestore_account_boundary_repository.dart';
import 'features/billing/data/billing_repository.dart';
import 'features/billing/data/store_billing_repository.dart';
import 'features/private_storage/data/android_private_vault.dart';
import 'features/settings/data/preferences_repository.dart';

const bool _enableAppCheck = bool.fromEnvironment(
  'SNAPARA_ENABLE_APP_CHECK',
  defaultValue: true,
);
const bool _usePlayBilling = bool.fromEnvironment(
  'SNAPARA_USE_PLAY_BILLING',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform != TargetPlatform.android ||
      appFlavor != 'staging') {
    throw StateError(
      'Snapara staging entrypoint requires the Android staging flavor.',
    );
  }

  final app = await Firebase.initializeApp();
  final projectId = app.options.projectId;
  if (projectId == 'snapara-app-6c224' || projectId == 'demo-snapara-phase2a') {
    throw StateError(
      'Staging entrypoint must target a dedicated staging Firebase project.',
    );
  }

  if (_enableAppCheck) {
    await AppCheckBootstrap.activate(app: app);
  }

  final auth = FirebaseAuth.instanceFor(app: app);
  final cloudBoundary = FirestoreAccountBoundaryRepository(
    firestore: FirebaseFirestore.instanceFor(app: app),
    functions: FirebaseFunctions.instanceFor(app: app),
  );
  final BillingRepository billing = _usePlayBilling
      ? StoreBillingRepository(
          readCurrentUid: () => auth.currentUser?.uid,
          fetchObfuscatedAccountId: cloudBoundary.fetchObfuscatedAccountId,
          functions: FirebaseFunctions.instanceFor(app: app),
        )
      : const PendingBillingRepository();

  runApp(
    MyApp(
      authentication: FirebaseAuthenticationRepository(auth),
      accountBoundary: cloudBoundary,
      remoteLifecycle: cloudBoundary,
      billing: billing,
      preferences: AndroidPreferencesRepository(),
      vaultGateway: AndroidPrivateVaultGateway(),
    ),
  );
}
