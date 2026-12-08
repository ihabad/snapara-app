import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

Matcher failsWith(StorageFailure failure) =>
    isA<StorageException>().having((e) => e.failure, 'failure', failure);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.snapara/private_storage_probe');

  testWidgets('native partitions preserve immutable synthetic originals', (
    _,
  ) async {
    final storage = AndroidPrivateStorageProbe();
    addTearDown(storage.close);
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final first = (
      environment: StorageEnvironment.syntheticTest,
      account: 'fixture-a-$suffix',
    );
    final second = (
      environment: StorageEnvironment.syntheticTest,
      account: 'fixture-b-$suffix',
    );
    final otherEnv = (
      environment: StorageEnvironment.syntheticPreview,
      account: first.account,
    );
    final input = Uint8List.fromList(
      List<int>.generate(1024 * 1024, (int i) => i % 251),
    );
    final expected = Uint8List.fromList(input);
    final clock = Stopwatch()..start();
    await storage.open(first);
    final openMs = clock.elapsedMilliseconds;
    clock.reset();
    final original = await storage.saveOriginal(input);
    final writeMs = clock.elapsedMilliseconds;
    clock.reset();
    final result = await storage.readMedia(original.id);
    final readMs = clock.elapsedMilliseconds;
    expect(result, orderedEquals(expected));
    expect(input, orderedEquals(expected));
    expect(original.byteCount, expected.length);
    expect(
      original.sha256,
      '631b84027d6b9e52b539c4e8373622d23032dfadc64d60af87339c9037e4f769',
    );
    final thumbnail = Uint8List.fromList([1, 2, 3, 4]);
    final derivative = await storage.saveThumbnail(original.id, thumbnail);
    expect(derivative.id, isNot(original.id));
    expect(await storage.readMedia(derivative.id), orderedEquals(thumbnail));
    await expectLater(
      storage.saveThumbnail(original.id, Uint8List(128 * 1024 + 1)),
      throwsA(failsWith(StorageFailure.limit)),
    );

    await storage.open(second);
    await expectLater(
      storage.readMedia(original.id),
      throwsA(failsWith(StorageFailure.missing)),
    );
    await storage.open(otherEnv);
    await expectLater(
      storage.readMedia(original.id),
      throwsA(failsWith(StorageFailure.missing)),
    );
    await storage.close();
    await expectLater(
      storage.readMedia(original.id),
      throwsA(failsWith(StorageFailure.locked)),
    );
    await storage.open(first);
    expect(await storage.readMedia(original.id), orderedEquals(expected));
    // Synthetic aggregate performance evidence only.
    // ignore: avoid_print
    print(
      'Phase 2C 1 MiB emulator smoke: open ${openMs}ms write ${writeMs}ms read ${readMs}ms',
    );
  });

  testWidgets('Android catalog, media and Keystore faults fail closed', (
    _,
  ) async {
    final evidence = (await channel.invokeMapMethod<String, Object>(
      'runSyntheticFaults',
    ))!;
    for (final caseName in [
      'exclusivePartitionWriter',
      'wrongMediaKey',
      'wrongDatabaseKeyAndEncryptedHeader',
      'modifiedCiphertext',
      'corruptedCatalogPreserved',
      'unwrittenReservationRecovered',
      'afterPublicationRecovery',
      'afterWriteRecovery',
      'truncatedPendingFailsClosed',
      'missingKeystoreAlias',
      'invalidWrappedKeyset',
      'migrationRollbackAndRetry',
    ]) {
      expect(evidence[caseName], isTrue, reason: caseName);
    }
    // ignore: avoid_print
    print('Phase 2C native fault suite: ${evidence['faultSuiteMs']}ms');
  });
}
