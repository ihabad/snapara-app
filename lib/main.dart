import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app/snapara_app.dart';

export 'app/snapara_app.dart' show MyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await Firebase.initializeApp();
  debugPrint('Firebase project: ${app.options.projectId}');
  runApp(const MyApp());
}
