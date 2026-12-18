import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

import '../neom_soundscape_engine.dart';
import 'neom_voice_capture.dart';
import 'neom_wav_sample_loader.dart';

/// Cross-platform microphone recorder for capturing voice mantras, humming,
/// acoustic singing bowls, flutes, or ambient instruments straight into
/// seamless [NeomLoopTrack] buffers.
///
/// Reuses `NeomVoiceCapture` (`AudioWorklet`) on Web and `FlutterSoundRecorder`
/// (raw PCM16 stream) on Android/iOS. Also supports importing any `.wav` file
/// via [pickWavSample] on all platforms (including desktop).
class NeomLoopRecorder {
  static const double maxLoopSeconds = 30.0;
  static const double minLoopSeconds = 0.4;
  static const int _nativeSampleRate = 44100;

  final NeomVoiceCapture _webCapture;
  final FlutterSoundRecorder _nativeRecorder = FlutterSoundRecorder();
  bool _nativeOpened = false;
  StreamController<Uint8List>? _nativeStream;
  StreamSubscription<Uint8List>? _nativeSub;

  bool _isRecording = false;
  bool get isRecording => _isRecording;

  int _sampleRate = _nativeSampleRate;
  int get sampleRate => _sampleRate;

  final BytesBuilder _pcmBytes = BytesBuilder(copy: false);
  final List<double> _waveform = [];
  List<double> get waveform => List.unmodifiable(_waveform);

  double _inputLevel = 0.0;
  double get inputLevel => _inputLevel;

  double get recordedSeconds {
    if (_sampleRate <= 0) return 0.0;
    return (_pcmBytes.length / 2) / _sampleRate;
  }

  /// Fired when mic input updates or when max duration is reached.
  void Function()? onUpdate;
  void Function()? onMaxDurationReached;

  NeomLoopRecorder({NeomVoiceCapture? voiceCapture})
    : _webCapture = voiceCapture ?? createNeomVoiceCapture();

  bool get supportsLiveMic =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> start() async {
    if (_isRecording) return;
    _pcmBytes.clear();
    _waveform.clear();
    _inputLevel = 0.0;

    if (kIsWeb) {
      _isRecording = true;
      try {
        final sr = await _webCapture.start(_onPcmChunk);
        _sampleRate = sr > 0 ? sr : _nativeSampleRate;
      } catch (_) {
        _isRecording = false;
        rethrow;
      }
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError(
        'La grabación directa de micrófono está disponible en Web, Android e iOS. En escritorio puedes importar un archivo .wav.',
      );
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      throw StateError('Permiso de micrófono denegado');
    }

    if (!_nativeOpened) {
      await _nativeRecorder.openRecorder();
      _nativeOpened = true;
    }

    _sampleRate = _nativeSampleRate;
    _nativeStream = StreamController<Uint8List>(sync: true);
    _nativeSub = _nativeStream!.stream.listen(_onPcmChunk);
    _isRecording = true;
    try {
      await _nativeRecorder.startRecorder(
        codec: Codec.pcm16,
        sampleRate: _nativeSampleRate,
        numChannels: 1,
        toStream: _nativeStream!.sink,
      );
    } catch (_) {
      _isRecording = false;
      await _cleanupNativeStream();
      rethrow;
    }
  }

  void _onPcmChunk(Uint8List monoPcm16) {
    if (!_isRecording || monoPcm16.length < 2) return;
    _pcmBytes.add(monoPcm16);

    // Compute live RMS level for visual meter
    final view = ByteData.sublistView(monoPcm16);
    final count = monoPcm16.length ~/ 2;
    double sumSq = 0.0;
    for (int i = 0; i < count; i++) {
      final s = view.getInt16(i * 2, Endian.little) / 32768.0;
      sumSq += s * s;
    }
    final rms = sqrt(sumSq / max(count, 1));
    _inputLevel = (_inputLevel * 0.45 + (rms * 2.8).clamp(0.0, 1.0) * 0.55)
        .clamp(0.0, 1.0);
    _waveform.add(_inputLevel.clamp(0.04, 1.0));
    if (_waveform.length > 48) _waveform.removeAt(0);

    onUpdate?.call();

    if (recordedSeconds >= maxLoopSeconds) {
      onMaxDurationReached?.call();
    }
  }

  /// Stops recording and returns a seamlessly crossfaded, normalized
  /// [NeomAudioSample], or null if too short.
  Future<NeomAudioSample?> stopAndBuildSample() async {
    if (!_isRecording) return null;
    _isRecording = false;
    _inputLevel = 0.0;

    try {
      if (kIsWeb) {
        await _webCapture.stop();
      } else {
        if (_nativeOpened) {
          await _nativeRecorder.stopRecorder();
        }
        await _cleanupNativeStream();
      }
    } catch (_) {
      // Preserve whatever PCM was already captured.
    }

    final rawBytes = _pcmBytes.takeBytes();
    final sampleCount = rawBytes.length ~/ 2;
    if (sampleCount < (_sampleRate * minLoopSeconds).round()) {
      return null;
    }

    final view = ByteData.sublistView(rawBytes);
    final floats = Float32List(sampleCount);
    const invScale = 1.0 / 32768.0;
    for (int i = 0; i < sampleCount; i++) {
      floats[i] = view.getInt16(i * 2, Endian.little) * invScale;
    }

    return NeomSoundscapeEngine.buildSeamlessLoopSample(
      floats,
      sampleRate: _sampleRate,
    );
  }

  /// Picks a `.wav` file from device storage and converts it into a seamless
  /// loop sample (works across Web, Android, iOS, and macOS).
  static Future<({String name, NeomAudioSample sample})?> pickWavSample() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['wav'],
    );
    if (file == null) return null;

    const maxImportBytes = 24 * 1024 * 1024; // 24 MB cap for loop import
    final builder = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (builder.length + chunk.length > maxImportBytes) {
        throw const FormatException('El archivo WAV supera el límite de 24 MB para loops.');
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    final decoded = NeomWavSampleLoader.decodeWavBytes(bytes);
    if (decoded == null) {
      throw const FormatException('Formato WAV no compatible (se requiere PCM 16-bit).');
    }

    final seamless = NeomSoundscapeEngine.buildSeamlessLoopSample(
      decoded.samples,
      sampleRate: decoded.sampleRate,
    );
    final cleanName = file.name.replaceAll(RegExp(r'\.wav$', caseSensitive: false), '');
    return (name: cleanName.isNotEmpty ? cleanName : 'Audio WAV', sample: seamless);
  }

  Future<void> _cleanupNativeStream() async {
    await _nativeSub?.cancel();
    _nativeSub = null;
    await _nativeStream?.close();
    _nativeStream = null;
  }

  Future<void> dispose() async {
    _isRecording = false;
    onUpdate = null;
    onMaxDurationReached = null;
    try {
      await _webCapture.dispose();
    } catch (_) {}
    await _cleanupNativeStream();
    if (_nativeOpened) {
      try {
        await _nativeRecorder.closeRecorder();
      } catch (_) {}
      _nativeOpened = false;
    }
  }
}
