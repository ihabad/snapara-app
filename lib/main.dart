import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/snapara_app.dart';
import 'features/authentication/data/app_check_bootstrap.dart';
import 'features/authentication/data/firebase_authentication_repository.dart';
import 'features/authentication/data/firestore_account_boundary_repository.dart';
import 'features/authentication/domain/account_boundary.dart';
import 'features/billing/data/billing_repository.dart';
import 'features/billing/data/store_billing_repository.dart';
import 'features/private_storage/data/android_private_vault.dart';
import 'features/settings/data/preferences_repository.dart';

export 'app/snapara_app.dart' show MyApp;

const bool _enableAppCheck = bool.fromEnvironment(
  'SNAPARA_ENABLE_APP_CHECK',
  defaultValue: false,
);
const bool _useCloudBoundary = bool.fromEnvironment(
  'SNAPARA_USE_CLOUD_BOUNDARY',
  defaultValue: false,
);
const bool _usePlayBilling = bool.fromEnvironment(
  'SNAPARA_USE_PLAY_BILLING',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await Firebase.initializeApp();
  if (_enableAppCheck) {
    await AppCheckBootstrap.activate(app: app);
  }
  final auth = FirebaseAuth.instanceFor(app: app);
  final FirestoreAccountBoundaryRepository? cloudBoundary = _useCloudBoundary
      ? FirestoreAccountBoundaryRepository(
          firestore: FirebaseFirestore.instanceFor(app: app),
          functions: FirebaseFunctions.instanceFor(app: app),
        )
      : null;
  final BillingRepository billing =
      (_usePlayBilling && cloudBoundary != null)
      ? StoreBillingRepository(
          readCurrentUid: () => auth.currentUser?.uid,
          fetchObfuscatedAccountId: cloudBoundary.fetchObfuscatedAccountId,
          functions: FirebaseFunctions.instanceFor(app: app),
        )
      : const PendingBillingRepository();

  runApp(
    MyApp(
      authentication: FirebaseAuthenticationRepository(auth),
      accountBoundary:
          cloudBoundary ?? const PendingRemoteAccountBoundaryRepository(),
      remoteLifecycle: cloudBoundary,
      billing: billing,
      preferences: AndroidPreferencesRepository(),
      vaultGateway: AndroidPrivateVaultGateway(),
    ),
  );
}
