import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.snapara/private_storage_probe');

  testWidgets('native storage pressure, Keystore and larger library', (
    _,
  ) async {
    final result = (await channel.invokeMapMethod<String, Object>(
      'runPhase2DValidation',
    ))!;
    expect(result['originals'], 96);
    expect(result['bytes'], 60 * 1024 * 1024);
    expect(result['pssMaxSampleKiB'], greaterThan(0));
    expect(result['keystoreLevel'], isA<String>());
    // Report aggregates only. The probe never logs account IDs or fixture bytes.
    // ignore: avoid_print
    print('Phase 2D Android synthetic storage sample $result');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
