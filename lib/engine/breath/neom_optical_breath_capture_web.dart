import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'neom_optical_breath_capture.dart';

NeomOpticalBreathCapture createNeomOpticalBreathCapture() =>
    _WebOpticalBreathCapture();

/// WASM-safe Web webcam capture sampling a tiny `64×48` grayscale buffer at
/// 10 FPS purely in memory. Zero video frames are rendered, saved, or sent.
class _WebOpticalBreathCapture implements NeomOpticalBreathCapture {
  static const int _frameW = 64;
  static const int _frameH = 48;

  web.MediaStream? _stream;
  web.HTMLVideoElement? _video;
  web.CanvasRenderingContext2D? _ctx;
  Timer? _timer;
  int _request = 0;
  bool _active = false;
  DateTime? _lastFrameAt;
  final Uint8List _lumaBuf = Uint8List(_frameW * _frameH);

  @override
  bool get isSupported => true;

  @override
  bool get isActive => _active;

  @override
  Future<void> start(
    void Function(Uint8List lumaBytes, int width, int height, double dtSeconds)
    onFrame,
  ) async {
    if (_active) return;
    final req = ++_request;

    try {
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(
            web.MediaStreamConstraints(
              audio: false.toJS,
              video: web.MediaTrackConstraints(
                width: 160.toJS,
                height: 120.toJS,
                frameRate: 10.toJS,
                facingMode: 'user'.toJS,
              ),
            ),
          )
          .toDart;

      if (req != _request) {
        _stopTracks(stream);
        return;
      }

      _stream = stream;
      final video = web.HTMLVideoElement()
        ..muted = true
        ..autoplay = true
        ..playsInline = true
        ..width = _frameW
        ..height = _frameH
        ..srcObject = stream;
      _video = video;

      await video.play().toDart;
      if (req != _request) {
        await stop();
        return;
      }

      final canvas = web.HTMLCanvasElement()
        ..width = _frameW
        ..height = _frameH;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (ctx == null) {
        await stop();
        throw StateError('No se pudo inicializar el lienzo 2D local.');
      }
      _ctx = ctx;
      _active = true;
      _lastFrameAt = DateTime.now();

      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!_active || req != _request) return;
        final v = _video;
        final c = _ctx;
        if (v == null || c == null || v.readyState < 2) return;
        try {
          c.drawImage(v, 0, 0, _frameW.toDouble(), _frameH.toDouble());
          final imgData = c.getImageData(0, 0, _frameW, _frameH);
          final rgba = imgData.data.toDart;
          final pxCount = _frameW * _frameH;
          if (rgba.length < pxCount * 4) return;
          for (int i = 0; i < pxCount; i++) {
            final base = i * 4;
            _lumaBuf[i] =
                (77 * rgba[base] + 150 * rgba[base + 1] + 29 * rgba[base + 2]) >>
                8;
          }
          final now = DateTime.now();
          final dt = _lastFrameAt == null
              ? 0.1
              : (now.difference(_lastFrameAt!).inMicroseconds / 1e6)
                    .clamp(0.03, 0.5);
          _lastFrameAt = now;
          onFrame(_lumaBuf, _frameW, _frameH, dt);
        } catch (_) {}
      });
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  void _stopTracks(web.MediaStream? stream) {
    if (stream == null) return;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
  }

  @override
  Future<void> stop() async {
    ++_request;
    _active = false;
    _timer?.cancel();
    _timer = null;
    _lastFrameAt = null;
    _stopTracks(_stream);
    _stream = null;
    try {
      _video?.pause();
      _video?.srcObject = null;
    } catch (_) {}
    _video = null;
    _ctx = null;
  }

  @override
  Future<void> dispose() => stop();
}
