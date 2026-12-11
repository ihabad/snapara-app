import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/capture_media.dart';
import 'android_capture_library.dart';

final class AndroidCameraDriver implements DeviceCaptureDriver {
  AndroidCameraDriver(this._library) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'cameraInterrupted') {
        _texture = null;
        _interruptions.add(null);
      }
    });
  }

  final AndroidCaptureLibrary _library;
  final _interruptions = StreamController<void>.broadcast();
  static const _channel = MethodChannel('app.snapara/native_media');
  CaptureTexture? _texture;
  int _generation = 0;

  @override
  CaptureTexture? get texture => _texture;

  @override
  Stream<void> get interruptions => _interruptions.stream;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async {
    final generation = ++_generation;
    _texture = null;
    final code = await _channel.invokeMethod<String>(
      requestAccess ? 'requestPermission' : 'permission',
    );
    if (generation != _generation) return CameraAccess.unavailable;
    final state = CameraAccess.values.asNameMap()[code];
    if (state != CameraAccess.ready) return state ?? CameraAccess.unavailable;
    final data = await _channel.invokeMapMethod<String, Object>('openCamera', {
      'front': facing == CameraFacing.front,
    });
    if (data == null || generation != _generation) {
      return CameraAccess.unavailable;
    }
    _texture = (
      id: data['id']! as int,
      width: data['width']! as int,
      height: data['height']! as int,
      quarterTurns: (data['rotation']! as int) ~/ 90,
      mirror: data['mirror']! as bool,
    );
    return CameraAccess.ready;
  }

  @override
  Future<NativePhoto> capture(CameraFacing facing) async {
    await _library.prepare();
    final response = (await _channel.invokeMapMethod<String, String>(
      'takePhoto',
    ))!;
    return _library.reviewNative(response['id']!, sha256: response['sha256']);
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<void> close() async {
    ++_generation;
    _texture = null;
    await _channel.invokeMethod<void>('closeCamera');
  }
}
