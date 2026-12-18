import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

import 'neom_voice_capture.dart';

/// Immutable snapshot of an active or completed Propiarmonía ("Omming") practice.
///
/// Tracks how long the practitioner actively vocalized sustained OM / humming
/// tones during meditation **without ever modifying the active generator frequency**.
class NeomPropiarmoniaSnapshot {
  final bool isTracking;
  final bool isOmmingNow;
  final double sessionSeconds;
  final double totalOmmingSeconds;
  final double currentPhraseSeconds;
  final double longestOmmingSeconds;
  final int ommingPhraseCount;
  final double liveRms;
  final double detectedVocalHz;
  final double harmonicResonance;

  const NeomPropiarmoniaSnapshot({
    this.isTracking = false,
    this.isOmmingNow = false,
    this.sessionSeconds = 0.0,
    this.totalOmmingSeconds = 0.0,
    this.currentPhraseSeconds = 0.0,
    this.longestOmmingSeconds = 0.0,
    this.ommingPhraseCount = 0,
    this.liveRms = 0.0,
    this.detectedVocalHz = 0.0,
    this.harmonicResonance = 0.0,
  });

  /// Fraction of the tracked meditation spent actively Omming (`0.0..1.0`).
  double get ommingRatio => sessionSeconds > 0.25
      ? (totalOmmingSeconds / sessionSeconds).clamp(0.0, 1.0)
      : 0.0;

  /// True when meaningful sustained OM chanting occurred (`>= 1s` or at least
  /// one full phrase). When false, session Omming telemetry is discarded so
  /// silent sessions are never cluttered with zero Omming records.
  bool get hasOmmingActivity =>
      totalOmmingSeconds >= 1.0 || ommingPhraseCount > 0;

  int get ommingPercent => (ommingRatio * 100).round();

  String get formattedOmmingTime => formatSeconds(totalOmmingSeconds);

  String get formattedSessionTime => formatSeconds(sessionSeconds);

  static String formatSeconds(double seconds) {
    final total = seconds.round().clamp(0, 359999);
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Pure-Dart vocal drone ("Omming") detector for Propiarmonía practice.
///
/// Distinguishes sustained voiced chanting (OM / AUM / resonant humming) from
/// background room noise and brief clicks using adaptive noise-floor gating,
/// tonal zero-crossing bounds, autocorrelation pitch periodicity, and
/// hysteresis so natural vocal vibrato never fragments a sustained chant.
class NeomPropiarmoniaAnalyzer {
  static const double _minOnsetSeconds = 0.24;
  static const double _releaseHangSeconds = 0.36;
  static const double _minPhraseCountSeconds = 0.75;
  static const double _minVocalHz = 60.0;
  static const double _maxVocalHz = 440.0;

  double _noiseFloor = 0.010;
  double _voicedAccum = 0.0;
  double _silenceAccum = 0.0;
  bool _inOmming = false;
  bool _countedCurrentPhrase = false;

  double _sessionSeconds = 0.0;
  double _totalOmmingSeconds = 0.0;
  double _currentPhraseSeconds = 0.0;
  double _longestOmmingSeconds = 0.0;
  int _phraseCount = 0;

  double _liveRms = 0.0;
  double _detectedVocalHz = 0.0;
  double _harmonicSum = 0.0;
  int _harmonicSamples = 0;

  // Ring buffer for pitch autocorrelation (~46 ms @ 44.1 kHz or ~92 ms @ 22 kHz)
  final List<double> _pitchWindow = [];
  static const int _maxPitchWindow = 2048;

  void reset() {
    _noiseFloor = 0.010;
    _voicedAccum = 0.0;
    _silenceAccum = 0.0;
    _inOmming = false;
    _countedCurrentPhrase = false;
    _sessionSeconds = 0.0;
    _totalOmmingSeconds = 0.0;
    _currentPhraseSeconds = 0.0;
    _longestOmmingSeconds = 0.0;
    _phraseCount = 0;
    _liveRms = 0.0;
    _detectedVocalHz = 0.0;
    _harmonicSum = 0.0;
    _harmonicSamples = 0;
    _pitchWindow.clear();
  }

  /// Feed a mono signed 16-bit little-endian PCM chunk.
  ///
  /// [targetCarrierHz] is read-only: used exclusively to score harmonic
  /// alignment with the currently playing sanctuary frequency.
  void processPcm16(
    Uint8List pcmBytes, {
    required int sampleRate,
    required double targetCarrierHz,
  }) {
    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount < 16 || sampleRate <= 0) return;

    final view = ByteData.sublistView(pcmBytes);
    final samples = Float32List(sampleCount);
    for (int i = 0; i < sampleCount; i++) {
      samples[i] = view.getInt16(i * 2, Endian.little) / 32768.0;
    }
    processFloatSamples(
      samples,
      sampleRate: sampleRate,
      targetCarrierHz: targetCarrierHz,
    );
  }

  /// Feed normalized mono float samples (`-1.0..1.0`).
  void processFloatSamples(
    Float32List samples, {
    required int sampleRate,
    required double targetCarrierHz,
  }) {
    if (samples.isEmpty || sampleRate <= 0) return;
    final dt = samples.length / sampleRate;
    _sessionSeconds += dt;

    double sumSq = 0.0;
    int zeroCrossings = 0;
    double prev = samples[0];
    for (int i = 0; i < samples.length; i++) {
      final s = samples[i];
      sumSq += s * s;
      if ((s >= 0.0 && prev < 0.0) || (s < 0.0 && prev >= 0.0)) {
        zeroCrossings++;
      }
      prev = s;
    }

    final rms = sqrt(sumSq / samples.length);
    _liveRms = (_liveRms * 0.65 + (rms * 3.8).clamp(0.0, 1.0) * 0.35);

    // Zero-crossing effective frequency: pure/voiced OM chanting sits low
    // (60..750 Hz ZCR), whereas white noise / hiss exceeds 1400 Hz ZCR.
    final zcrHz = zeroCrossings / (2.0 * dt);

    // Append decimated samples for lightweight autocorrelation pitch check
    for (int i = 0; i < samples.length; i += 2) {
      _pitchWindow.add(samples[i]);
    }
    if (_pitchWindow.length > _maxPitchWindow) {
      _pitchWindow.removeRange(0, _pitchWindow.length - _maxPitchWindow);
    }

    final threshold = max(0.018, _noiseFloor * 2.5);
    final energyOk = rms >= threshold;
    final zcrTonal = zcrHz >= 45.0 && zcrHz <= 900.0;

    double periodicity = 0.0;
    double pitchHz = 0.0;
    if (energyOk && zcrTonal && _pitchWindow.length >= 512) {
      final est = _estimateVocalPitch(_pitchWindow, sampleRate / 2.0);
      pitchHz = est.hz;
      periodicity = est.periodicity;
    }

    final isVoicedFrame = energyOk && zcrTonal && periodicity >= 0.38;

    if (!energyOk) {
      // Gently adapt ambient floor during quiet frames
      _noiseFloor = (_noiseFloor * 0.96 + rms * 0.04).clamp(0.004, 0.06);
    }

    if (isVoicedFrame) {
      _silenceAccum = 0.0;
      _voicedAccum += dt;
      if (pitchHz >= _minVocalHz && pitchHz <= _maxVocalHz) {
        _detectedVocalHz = _detectedVocalHz <= 0
            ? pitchHz
            : _detectedVocalHz * 0.72 + pitchHz * 0.28;
        if (targetCarrierHz > 20.0) {
          final score = computeOctaveHarmonicMatch(pitchHz, targetCarrierHz);
          _harmonicSum += score;
          _harmonicSamples++;
        }
      }

      if (!_inOmming && _voicedAccum >= _minOnsetSeconds) {
        _inOmming = true;
        _countedCurrentPhrase = false;
        // Credit the confirmed onset duration
        _totalOmmingSeconds += _voicedAccum;
        _currentPhraseSeconds = _voicedAccum;
      } else if (_inOmming) {
        _totalOmmingSeconds += dt;
        _currentPhraseSeconds += dt;
      }

      if (_inOmming) {
        if (!_countedCurrentPhrase &&
            _currentPhraseSeconds >= _minPhraseCountSeconds) {
          _countedCurrentPhrase = true;
          _phraseCount++;
        }
        if (_currentPhraseSeconds > _longestOmmingSeconds) {
          _longestOmmingSeconds = _currentPhraseSeconds;
        }
      }
    } else {
      if (_inOmming) {
        _silenceAccum += dt;
        if (_silenceAccum >= _releaseHangSeconds) {
          _inOmming = false;
          _voicedAccum = 0.0;
          _currentPhraseSeconds = 0.0;
          _countedCurrentPhrase = false;
          _detectedVocalHz = 0.0;
        }
      } else {
        _voicedAccum = max(0.0, _voicedAccum - dt * 1.5);
        if (_voicedAccum == 0.0) _detectedVocalHz = 0.0;
      }
    }
  }

  /// Octave-invariant harmonic alignment between the user's vocal pitch and
  /// the currently playing frequency (`1.0` for unison/octave, high for 5th/4th).
  static double computeOctaveHarmonicMatch(double vocalHz, double carrierHz) {
    if (vocalHz <= 0 || carrierHz <= 0) return 0.0;
    double ratio = vocalHz / carrierHz;
    while (ratio < 1.0) {
      ratio *= 2.0;
    }
    while (ratio >= 2.0) {
      ratio /= 2.0;
    }
    // Semitone distance to unison/octave (1.0 or 2.0) or perfect fifth (1.5)
    final centsToUnison = min(
      (1200.0 * (log(ratio) / ln2)).abs(),
      (1200.0 * (log(2.0 / ratio) / ln2)).abs(),
    );
    final centsToFifth = (1200.0 * (log(ratio / 1.5) / ln2)).abs();
    final unisonScore = exp(-(centsToUnison * centsToUnison) / (2 * 95 * 95));
    final fifthScore = 0.85 * exp(-(centsToFifth * centsToFifth) / (2 * 85 * 85));
    return max(unisonScore, fifthScore).clamp(0.0, 1.0);
  }

  ({double hz, double periodicity}) _estimateVocalPitch(
    List<double> buf,
    double effectiveSampleRate,
  ) {
    final n = buf.length;
    final minLag = max(8, (effectiveSampleRate / _maxVocalHz).floor());
    final maxLag = min(n ~/ 2, (effectiveSampleRate / _minVocalHz).ceil());
    if (maxLag <= minLag) return (hz: 0.0, periodicity: 0.0);

    // Use the trailing window for lowest latency
    final start = max(0, n - maxLag * 2);
    final len = n - start - maxLag;
    if (len < 64) return (hz: 0.0, periodicity: 0.0);

    double bestCorr = 0.0;
    int bestLag = 0;

    // Step by 2 samples for ultra-lightweight real-time performance
    for (int lag = minLag; lag <= maxLag; lag += 2) {
      double num = 0.0;
      double denA = 0.0;
      double denB = 0.0;
      for (int i = 0; i < len; i += 2) {
        final a = buf[start + i];
        final b = buf[start + i + lag];
        num += a * b;
        denA += a * a;
        denB += b * b;
      }
      final den = sqrt(denA * denB);
      if (den > 1e-7) {
        final corr = num / den;
        if (corr > bestCorr) {
          bestCorr = corr;
          bestLag = lag;
        }
      }
    }

    if (bestLag <= 0 || bestCorr < 0.25) {
      return (hz: 0.0, periodicity: bestCorr.clamp(0.0, 1.0));
    }
    return (
      hz: effectiveSampleRate / bestLag,
      periodicity: bestCorr.clamp(0.0, 1.0),
    );
  }

  NeomPropiarmoniaSnapshot buildSnapshot({required bool isTracking}) {
    return NeomPropiarmoniaSnapshot(
      isTracking: isTracking,
      isOmmingNow: isTracking && _inOmming,
      sessionSeconds: _sessionSeconds,
      totalOmmingSeconds: _totalOmmingSeconds,
      currentPhraseSeconds: _currentPhraseSeconds,
      longestOmmingSeconds: _longestOmmingSeconds,
      ommingPhraseCount: _phraseCount,
      liveRms: isTracking ? _liveRms : 0.0,
      detectedVocalHz: isTracking ? _detectedVocalHz : 0.0,
      harmonicResonance: _harmonicSamples > 0
          ? (_harmonicSum / _harmonicSamples).clamp(0.0, 1.0)
          : 0.0,
    );
  }
}

/// Cross-platform microphone listener for Propiarmonía (Omming practice).
///
/// Runs simultaneously alongside audio playback without stopping sound or
/// changing the generator's root frequency. Measures exact Omming duration,
/// chant breath count, longest sustained OM, and harmonic vocal resonance.
class NeomPropiarmoniaTracker {
  static const int _nativeSampleRate = 22050;

  final NeomVoiceCapture _webCapture;
  final FlutterSoundRecorder _nativeRecorder = FlutterSoundRecorder();
  final NeomPropiarmoniaAnalyzer analyzer = NeomPropiarmoniaAnalyzer();

  bool _nativeOpened = false;
  StreamController<Uint8List>? _nativeStream;
  StreamSubscription<Uint8List>? _nativeSub;
  Timer? _uiPulseTimer;

  bool _isTracking = false;
  bool get isTracking => _isTracking;

  int _sampleRate = _nativeSampleRate;
  double Function()? _readTargetCarrierHz;

  /// Fired whenever live Omming telemetry updates.
  void Function(NeomPropiarmoniaSnapshot snapshot)? onUpdate;

  NeomPropiarmoniaTracker({NeomVoiceCapture? voiceCapture})
    : _webCapture = voiceCapture ?? createNeomVoiceCapture();

  bool get supportsLiveMic =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  NeomPropiarmoniaSnapshot get snapshot =>
      analyzer.buildSnapshot(isTracking: _isTracking);

  Future<void> start({
    required double Function() readTargetCarrierHz,
    bool resetMetrics = false,
  }) async {
    if (_isTracking) return;
    _readTargetCarrierHz = readTargetCarrierHz;
    if (resetMetrics) analyzer.reset();

    if (kIsWeb) {
      _isTracking = true;
      try {
        final sr = await _webCapture.start(_onPcmChunk);
        _sampleRate = sr > 0 ? sr : 44100;
      } catch (_) {
        _isTracking = false;
        rethrow;
      }
      _startUiPulse();
      onUpdate?.call(snapshot);
      return;
    }

    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      throw UnsupportedError(
        'La medición de Omming en vivo está disponible en Web, Android e iOS.',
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
    _isTracking = true;
    try {
      await _nativeRecorder.startRecorder(
        codec: Codec.pcm16,
        sampleRate: _nativeSampleRate,
        numChannels: 1,
        toStream: _nativeStream!.sink,
      );
    } catch (_) {
      _isTracking = false;
      await _cleanupNativeStream();
      rethrow;
    }
    _startUiPulse();
    onUpdate?.call(snapshot);
  }

  void _startUiPulse() {
    _uiPulseTimer?.cancel();
    _uiPulseTimer = Timer.periodic(const Duration(milliseconds: 220), (_) {
      if (_isTracking) onUpdate?.call(snapshot);
    });
  }

  void _onPcmChunk(Uint8List monoPcm16) {
    if (!_isTracking || monoPcm16.length < 2) return;
    final carrierHz = _readTargetCarrierHz?.call() ?? 136.1;
    analyzer.processPcm16(
      monoPcm16,
      sampleRate: _sampleRate,
      targetCarrierHz: carrierHz,
    );
  }

  Future<NeomPropiarmoniaSnapshot> stop() async {
    _uiPulseTimer?.cancel();
    _uiPulseTimer = null;
    if (!_isTracking) return snapshot;
    _isTracking = false;

    if (kIsWeb) {
      try {
        await _webCapture.stop();
      } catch (_) {}
    } else {
      try {
        await _nativeRecorder.stopRecorder();
      } catch (_) {}
      await _cleanupNativeStream();
    }

    final snap = snapshot;
    onUpdate?.call(snap);
    return snap;
  }

  void resetMetrics() {
    analyzer.reset();
    onUpdate?.call(snapshot);
  }

  Future<void> _cleanupNativeStream() async {
    await _nativeSub?.cancel();
    _nativeSub = null;
    await _nativeStream?.close();
    _nativeStream = null;
  }

  Future<void> dispose() async {
    await stop();
    if (kIsWeb) {
      try {
        await _webCapture.dispose();
      } catch (_) {}
    } else if (_nativeOpened) {
      try {
        await _nativeRecorder.closeRecorder();
      } catch (_) {}
      _nativeOpened = false;
    }
  }
}
