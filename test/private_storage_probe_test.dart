import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/private-storage');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const first = (
    environment: StorageEnvironment.syntheticTest,
    account: 'fixture-first',
  );
  const second = (
    environment: StorageEnvironment.syntheticTest,
    account: 'fixture-second',
  );
  final locked = isA<StorageException>().having(
    (e) => e.failure,
    'failure',
    StorageFailure.locked,
  );

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('late results are withheld after a switch and new operations use the new lease', () async {
    final read = Completer<Uint8List>();
    final failedRead = Completer<Uint8List>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'open':
          return call.arguments['account'];
        case 'readMedia':
          if (call.arguments['lease'] == first.account) {
            return call.arguments['id'] == 'fixture-failed'
                ? failedRead.future
                : read.future;
          }
          expect(call.arguments['lease'], second.account);
          return Uint8List.fromList([2]);
        default:
          return null;
      }
    });
    final probe = AndroidPrivateStorageProbe(channel);
    await probe.open(first);
    final late = probe.readMedia('fixture-original');
    final rejected = expectLater(late, throwsA(locked));
    final failureRejected = expectLater(
      probe.readMedia('fixture-failed'),
      throwsA(locked),
    );
    await probe.open(second);
    read.complete(Uint8List.fromList([1]));
    failedRead.completeError(PlatformException(code: 'integrity'));
    await rejected;
    await failureRejected;
    expect(await probe.readMedia('fixture-original'), [2]);
    await probe.close();
    await expectLater(probe.readMedia('fixture-original'), throwsA(locked));
  });

  test('a failed open and an absent native binding both fail closed', () async {
    final probe = AndroidPrivateStorageProbe(channel);
    await expectLater(
      probe.open(first),
      throwsA(
        isA<StorageException>().having(
          (error) => error.failure,
          'failure',
          StorageFailure.unavailable,
        ),
      ),
    );
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'recovery'),
    );
    await expectLater(
      probe.open(first),
      throwsA(
        isA<StorageException>().having(
          (error) => error.failure,
          'failure',
          StorageFailure.recovery,
        ),
      ),
    );
    await expectLater(probe.readMedia('fixture-original'), throwsA(locked));
  });
}
