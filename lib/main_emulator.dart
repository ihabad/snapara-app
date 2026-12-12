import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/snapara_app.dart';
import 'features/authentication/data/firebase_authentication_repository.dart';
import 'features/authentication/data/firestore_account_boundary_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      defaultTargetPlatform != TargetPlatform.android ||
      appFlavor != 'local') {
    throw StateError(
      'The Firebase emulator requires the local Android debug variant.',
    );
  }

  final app = await Firebase.initializeApp();
  if (app.options.projectId != 'demo-snapara-phase2a') {
    throw StateError(
      'The local build must use the Snapara demo Firebase project.',
    );
  }

  final auth = FirebaseAuth.instanceFor(app: app);
  final firestore = FirebaseFirestore.instanceFor(app: app);
  final functions = FirebaseFunctions.instanceFor(app: app);
  await auth.useAuthEmulator('10.0.2.2', 19099);
  firestore.useFirestoreEmulator('10.0.2.2', 18080);
  functions.useFunctionsEmulator('10.0.2.2', 15001);
  final cloudBoundary = FirestoreAccountBoundaryRepository(
    firestore: firestore,
    functions: functions,
  );
  runApp(
    MyApp(
      authentication: FirebaseAuthenticationRepository(auth),
      accountBoundary: cloudBoundary,
      remoteLifecycle: cloudBoundary,
      emulatorPreview: true,
    ),
  );
}
