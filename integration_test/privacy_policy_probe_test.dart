import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snapara_app/features/private_storage/data/android_privacy_probe.dart';
import 'package:snapara_app/features/private_storage/domain/device_presence.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.snapara/private_storage_probe');
  const privacy = AndroidPrivacyProbe(channel);

  testWidgets('Android reports OS clock and credential prerequisites', (
    _,
  ) async {
    final first = await privacy.read();
    final second = await privacy.read();
    expect(second.clock?.bootSession, first.clock?.bootSession);
    if (first.clock case final clock?) {
      expect(second.clock?.elapsed, greaterThanOrEqualTo(clock.elapsed));
    }
    const owner = (
      environment: StorageEnvironment.syntheticTest,
      account: 'fixture-privacy',
    );
    final presence = DevicePresence()
      ..selectAccount(owner)
      ..updateSecurity(second.security)
      ..setVisibility(PrivateAppVisibility.foreground);
    expect(presence.permits(owner), isFalse);
    if (second.security != DeviceSecurity.ready) {
      expect(presence.begin(), isNull);
    }
    // Report capability only. The test never changes the device credential.
    // ignore: avoid_print
    print(
      'Android privacy facts: security=${second.security.name}, '
      'boot available=${second.clock != null}',
    );
  });

  testWidgets('ZIP contains only chosen original PNG and retains bytes', (
    _,
  ) async {
    final result = (await channel.invokeMapMethod<String, bool>(
      'runSyntheticOriginalZip',
    ))!;
    expect(result, {
      'selectedOriginalOnly': true,
      'originalDigestPreserved': true,
      'rejectedForeignAndDerived': true,
    });
  });
}
