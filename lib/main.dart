import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/snapara_app.dart';
import 'features/authentication/data/firebase_authentication_repository.dart';
import 'features/private_storage/data/android_private_vault.dart';
import 'features/settings/data/preferences_repository.dart';

export 'app/snapara_app.dart' show MyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await Firebase.initializeApp();
  runApp(
    MyApp(
      authentication: FirebaseAuthenticationRepository(
        FirebaseAuth.instanceFor(app: app),
      ),
      preferences: AndroidPreferencesRepository(),
      vaultGateway: AndroidPrivateVaultGateway(),
    ),
  );
}
