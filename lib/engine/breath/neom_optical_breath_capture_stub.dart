import 'dart:typed_data';

import 'neom_optical_breath_capture.dart';

NeomOpticalBreathCapture createNeomOpticalBreathCapture() =>
    _StubOpticalBreathCapture();

class _StubOpticalBreathCapture implements NeomOpticalBreathCapture {
  @override
  bool get isSupported => false;

  @override
  bool get isActive => false;

  @override
  Future<void> start(
    void Function(Uint8List lumaBytes, int width, int height, double dtSeconds)
    onFrame,
  ) async {
    throw UnsupportedError(
      'Optical webcam breath capture is only enabled on Web.',
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
