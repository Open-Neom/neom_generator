import 'dart:async';
import 'dart:typed_data';

import 'neom_optical_breath_analyzer.dart';
import 'neom_optical_breath_capture_stub.dart'
    if (dart.library.js_interop) 'neom_optical_breath_capture_web.dart'
    as impl;

/// Platform interface for opt-in local webcam luminance capture used by
/// [NeomOpticalBreathTracker].
abstract interface class NeomOpticalBreathCapture {
  bool get isSupported;
  bool get isActive;

  Future<void> start(
    void Function(Uint8List lumaBytes, int width, int height, double dtSeconds)
    onFrame,
  );

  Future<void> stop();
  Future<void> dispose();
}

NeomOpticalBreathCapture createNeomOpticalBreathCapture() =>
    impl.createNeomOpticalBreathCapture();

/// Opt-in, 100% local on-device optical breathing-rate tracker.
///
/// Captures tiny `64×48` grayscale torso frames in RAM at ~10 FPS to estimate
/// breathing cadence (`RPM`) via vertical chest/shoulder micro-motion without
/// recording, persisting, or transmitting any camera imagery.
class NeomOpticalBreathTracker {
  final NeomOpticalBreathCapture _capture;
  final NeomOpticalBreathAnalyzer analyzer = NeomOpticalBreathAnalyzer();

  bool _isTracking = false;
  Timer? _uiPulseTimer;

  void Function(NeomOpticalBreathSnapshot snapshot)? onUpdate;

  NeomOpticalBreathTracker({NeomOpticalBreathCapture? capture})
    : _capture = capture ?? createNeomOpticalBreathCapture();

  bool get isSupported => _capture.isSupported;
  bool get isTracking => _isTracking;

  NeomOpticalBreathSnapshot get snapshot =>
      analyzer.buildSnapshot(isTracking: _isTracking);

  Future<void> start({bool resetMetrics = true}) async {
    if (_isTracking) return;
    if (!isSupported) {
      throw UnsupportedError(
        'El sensor óptico de respiración por cámara está disponible en Web.',
      );
    }
    if (resetMetrics) analyzer.reset();
    _isTracking = true;
    try {
      await _capture.start((luma, width, height, dt) {
        if (!_isTracking) return;
        analyzer.processLuminanceFrame(
          luma,
          width: width,
          height: height,
          dtSeconds: dt,
        );
      });
    } catch (_) {
      _isTracking = false;
      rethrow;
    }
    _uiPulseTimer?.cancel();
    _uiPulseTimer = Timer.periodic(const Duration(milliseconds: 280), (_) {
      if (_isTracking) onUpdate?.call(snapshot);
    });
    onUpdate?.call(snapshot);
  }

  Future<NeomOpticalBreathSnapshot> stop() async {
    _uiPulseTimer?.cancel();
    _uiPulseTimer = null;
    if (!_isTracking) return snapshot;
    _isTracking = false;
    try {
      await _capture.stop();
    } catch (_) {}
    final snap = snapshot;
    onUpdate?.call(snap);
    return snap;
  }

  void resetMetrics() {
    analyzer.reset();
    onUpdate?.call(snapshot);
  }

  Future<void> dispose() async {
    await stop();
    try {
      await _capture.dispose();
    } catch (_) {}
  }
}
