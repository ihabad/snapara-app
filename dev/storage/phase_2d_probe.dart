import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:snapara_app/features/private_storage/data/android_private_storage_probe.dart';
import 'package:snapara_app/features/private_storage/data/android_privacy_probe.dart';
import 'package:snapara_app/features/private_storage/domain/private_storage.dart';
import 'package:snapara_app/main_showcase.dart' as showcase;

const _channel = MethodChannel('app.snapara/private_storage_probe');

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final route = binding.platformDispatcher.defaultRouteName.split('/').skip(1);
  final parts = route.toList();
  if (parts.length < 2 || !RegExp(r'^[a-f0-9]{12}$').hasMatch(parts[1])) {
    debugPrint('PHASE2D INVALID_ROUTE');
    return;
  }
  final run = parts[1];
  if (parts case ['showcase', _]) {
    showcase.main();
    return;
  }
  runApp(const SizedBox.shrink());
  await binding.endOfFrame;
  try {
    switch (parts) {
      case ['arm', _, final boundary]:
        await _channel.invokeMethod<void>('armPhase2DInterruption', {
          'run': run,
          'boundary': boundary,
        });
        throw StateError('Expected process termination');
      case ['recover', _, final boundary, final original, final pending]:
        final recovered = await _channel.invokeMethod<bool>(
          'recoverPhase2DInterruption',
          {
            'run': run,
            'boundary': boundary,
            'original': original,
            'pending': pending,
          },
        );
        if (recovered != true) throw StateError('Recovery failed');
      case ['background', _]:
        await _backgroundRoundTrip(binding, run);
      case ['devicecheck', _]:
        await _deviceCheck(run);
      default:
        throw StateError('Invalid fixture mode');
    }
  } catch (error) {
    final failure = switch (error) {
      PlatformException(:final code) => code,
      StorageException(:final failure) => failure.name,
      _ => 'assertion',
    };
    debugPrint('PHASE2D FAILED $run $failure');
  }
}

Future<void> _deviceCheck(String run) async {
  final facts = await const AndroidPrivacyProbe().read();
  final faults = await _channel.invokeMapMethod<String, Object>(
    'runSyntheticFaults',
  );
  final zip = await _channel.invokeMapMethod<String, bool>(
    'runSyntheticOriginalZip',
  );
  final library = await _channel.invokeMapMethod<String, Object>(
    'runPhase2DValidation',
  );
  if (faults == null ||
      faults.length != 13 ||
      faults.entries
          .where((entry) => entry.key != 'faultSuiteMs')
          .any((entry) => entry.value != true) ||
      zip == null ||
      zip.length != 3 ||
      zip.values.any((pass) => !pass) ||
      library?['originals'] != 96 ||
      library?['bytes'] != 60 * 1024 * 1024) {
    throw StateError('Synthetic storage suite failed');
  }
  debugPrint(
    'PHASE2D DEVICE_PASSED $run security=${facts.security.name} '
    'bootAvailable=${facts.clock != null} $library',
  );
}

Future<void> _backgroundRoundTrip(WidgetsBinding binding, String run) async {
  final observer = _ReturnFromBackground();
  final storage = AndroidPrivateStorageProbe();
  final identity = (
    environment: StorageEnvironment.syntheticTest,
    account: 'fixture-p2d-life-$run',
  );
  final bytes = Uint8List.fromList([77, 12, 78]);
  binding.addObserver(observer);
  try {
    await storage.open(identity);
    final original = await storage.saveOriginal(bytes);
    debugPrint('PHASE2D BACKGROUND_READY $run');
    await observer.returned;
    try {
      await storage.readMedia(original.id);
      throw StateError('Backgrounded lease remained usable');
    } on StorageException catch (error) {
      if (error.failure != StorageFailure.locked) rethrow;
    }
    await storage.open(identity);
    if (!listEquals(await storage.readMedia(original.id), bytes)) {
      throw StateError('Original changed while backgrounded');
    }
    debugPrint('PHASE2D BACKGROUND_PASSED $run');
  } finally {
    binding.removeObserver(observer);
    await storage.close();
  }
}

final class _ReturnFromBackground extends WidgetsBindingObserver {
  final _returned = Completer<void>();
  bool _backgrounded = false;

  Future<void> get returned => _returned.future;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _backgrounded = true;
    }
    if (_backgrounded &&
        state == AppLifecycleState.resumed &&
        !_returned.isCompleted) {
      _returned.complete();
    }
  }
}
