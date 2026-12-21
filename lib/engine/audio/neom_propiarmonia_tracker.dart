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

  /// Acoustic breathing cadence estimated from the same microphone PCM stream
  /// by isolating aperiodic airflow bursts (`160–4200 Hz` ZCR, low periodicity)
  /// from voiced OM chanting. Works best with earbuds/headset mics near mouth.
  final double detectedBreathRpm;
  final int detectedBreathCount;
  final double breathConfidence;
  final bool isBreathActive;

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
    this.detectedBreathRpm = 0.0,
    this.detectedBreathCount = 0,
    this.breathConfidence = 0.0,
    this.isBreathActive = false,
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

  /// True when acoustic breathing cadence has sufficient periodic confidence.
  bool get hasBreathActivity =>
      detectedBreathRpm >= 4.0 && breathConfidence >= 0.30;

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

  // Parallel acoustic breathing cadence estimator (zero extra mic streams).
  final NeomAcousticBreathEstimator breathEstimator =
      NeomAcousticBreathEstimator();

  /// Fast zero-allocation getters read directly by 60 FPS visual loops.
  double get liveRms => _liveRms;
  bool get isOmmingNow => _inOmming;
  double get detectedVocalHz => _detectedVocalHz;
  double get harmonicResonance => _harmonicSamples > 0
      ? (_harmonicSum / _harmonicSamples).clamp(0.0, 1.0)
      : 0.0;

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
    breathEstimator.reset();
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
    double diffSq = 0.0;
    int zeroCrossings = 0;
    double prev = samples[0];
    for (int i = 0; i < samples.length; i++) {
      final s = samples[i];
      sumSq += s * s;
      final d = s - prev;
      diffSq += d * d;
      if ((s >= 0.0 && prev < 0.0) || (s < 0.0 && prev >= 0.0)) {
        zeroCrossings++;
      }
      prev = s;
    }

    final rms = sqrt(sumSq / samples.length);
    final airflowRms = sqrt(diffSq / samples.length);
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

    // Feed parallel acoustic breath estimator using pre-emphasized airflow energy.
    breathEstimator.processFrame(
      dtSeconds: dt,
      rms: rms,
      airflowRms: airflowRms,
      zcrHz: zcrHz,
      periodicity: periodicity,
      isVoicedFrame: isVoicedFrame,
    );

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
      detectedBreathRpm: breathEstimator.detectedRpm,
      detectedBreathCount: breathEstimator.detectedCount,
      breathConfidence: breathEstimator.confidence,
      isBreathActive: isTracking && breathEstimator.isBreathActive,
    );
  }
}

/// Pure-Dart acoustic breathing cadence estimator piggybacking on the existing
/// Propiarmonía microphone PCM stream (zero extra permissions).
///
/// Separates turbulent breath airflow (high pre-emphasis difference energy,
/// mid/high ZCR, low tonal periodicity) from voiced OM chanting and low-Hz
/// pure binaural sine speaker bleed, then estimates breathing RPM (`4–24 RPM`)
/// via normalized envelope autocorrelation with strict noise rejection.
class NeomAcousticBreathEstimator {
  static const double _sampleHz = 10.0;
  static const double _bucketDt = 1.0 / _sampleHz;
  static const int _maxBufferLen = 320; // 32 s @ 10 Hz
  static const int _minLag = 24; // 2.4 s -> 25 RPM max
  static const int _maxLag = 150; // 15.0 s -> 4 RPM min

  final List<double> _envBuffer = [];
  double _airFloor = 0.004;
  double _bucketAccum = 0.0;
  double _bucketSum = 0.0;
  int _bucketCount = 0;

  double _rpm = 0.0;
  double _confidence = 0.0;
  int _count = 0;
  bool _active = false;
  double _activeAccum = 0.0;
  bool _countedBurst = false;
  double _elapsedSeconds = 0.0;
  double _lastBurstEnd = -10.0;
  int _evalCounter = 0;

  double get detectedRpm => _rpm;
  double get confidence => _confidence;
  int get detectedCount => _count;
  bool get isBreathActive => _active;

  void reset() {
    _envBuffer.clear();
    _airFloor = 0.004;
    _bucketAccum = 0.0;
    _bucketSum = 0.0;
    _bucketCount = 0;
    _rpm = 0.0;
    _confidence = 0.0;
    _count = 0;
    _active = false;
    _activeAccum = 0.0;
    _countedBurst = false;
    _elapsedSeconds = 0.0;
    _lastBurstEnd = -10.0;
    _evalCounter = 0;
  }

  void processFrame({
    required double dtSeconds,
    required double rms,
    required double airflowRms,
    required double zcrHz,
    required double periodicity,
    required bool isVoicedFrame,
  }) {
    if (dtSeconds <= 0 || dtSeconds > 1.0) return;
    _elapsedSeconds += dtSeconds;

    // Turbulent breath airflow has mid-to-high ZCR and low periodicity.
    // Pure low-Hz speaker sine bleed has low airflowRms/rms ratio & low ZCR.
    final isTurbulentBand =
        !isVoicedFrame &&
        periodicity < 0.36 &&
        zcrHz >= 160.0 &&
        zcrHz <= 4600.0 &&
        rms < 0.48;

    // Gently track quiet ambient airflow floor when energy is close to baseline.
    if (airflowRms < _airFloor * 1.45) {
      _airFloor = (_airFloor * 0.96 + airflowRms * 0.04).clamp(0.001, 0.08);
    }

    final excess = isTurbulentBand
        ? max(0.0, airflowRms - _airFloor * 1.15)
        : 0.0;

    _bucketAccum += dtSeconds;
    _bucketSum += excess;
    _bucketCount++;

    while (_bucketAccum >= _bucketDt) {
      _bucketAccum -= _bucketDt;
      final avg = _bucketCount > 0 ? _bucketSum / _bucketCount : excess;
      _pushEnvelopeSample(avg);
      _bucketSum = avg;
      _bucketCount = 1;
    }
  }

  void _pushEnvelopeSample(double val) {
    _envBuffer.add(val);
    if (_envBuffer.length > _maxBufferLen) {
      _envBuffer.removeAt(0);
    }
    final n = _envBuffer.length;
    final smoothed = n >= 3
        ? (_envBuffer[n - 1] + _envBuffer[n - 2] + _envBuffer[n - 3]) / 3.0
        : val;

    // Adaptive burst detection for breath cycle count.
    final win = min(n, 120);
    double sum = 0.0;
    double sumSq = 0.0;
    for (int i = n - win; i < n; i++) {
      final v = _envBuffer[i];
      sum += v;
      sumSq += v * v;
    }
    final mean = win > 0 ? sum / win : 0.0;
    final stdDev =
        win > 0 ? sqrt(max(0.0, (sumSq / win) - mean * mean)) : 0.0;

    final burstThreshold = max(0.0032, mean + stdDev * 0.45);
    if (smoothed >= burstThreshold) {
      _active = true;
      _activeAccum += _bucketDt;
      if (!_countedBurst &&
          _activeAccum >= 0.28 &&
          (_elapsedSeconds - _lastBurstEnd) >= 2.0) {
        _countedBurst = true;
        _count++;
        _lastBurstEnd = _elapsedSeconds;
      }
    } else {
      _active = false;
      _activeAccum = 0.0;
      _countedBurst = false;
    }

    _evalCounter++;
    if (_evalCounter >= 5 && n >= 90) {
      _evalCounter = 0;
      _estimateCadence();
    }
  }

  void _estimateCadence() {
    final n = _envBuffer.length;
    if (n < 90) return;

    // Smooth with 3-tap moving average and subtract rolling mean.
    final smooth = Float64List(n);
    double mean = 0.0;
    for (int i = 0; i < n; i++) {
      final prev = i > 0 ? _envBuffer[i - 1] : _envBuffer[i];
      final next = i < n - 1 ? _envBuffer[i + 1] : _envBuffer[i];
      final v = (prev + _envBuffer[i] + next) / 3.0;
      smooth[i] = v;
      mean += v;
    }
    mean /= n;

    double energy = 0.0;
    for (int i = 0; i < n; i++) {
      smooth[i] -= mean;
      energy += smooth[i] * smooth[i];
    }

    final rms = sqrt(energy / n);
    // Reject near-silent or steady flat white noise (tiny envelope modulation).
    if (rms < 0.0014 || mean < 0.0008) {
      _confidence *= 0.80;
      return;
    }

    final maxLag = min(_maxLag, n ~/ 2);
    if (maxLag <= _minLag + 2) return;

    final corrs = Float64List(maxLag + 1);
    double globalBest = 0.0;
    int globalBestLag = 0;

    for (int lag = _minLag; lag <= maxLag; lag++) {
      final len = n - lag;
      double num = 0.0;
      double denA = 0.0;
      double denB = 0.0;
      for (int i = 0; i < len; i++) {
        final a = smooth[i];
        final b = smooth[i + lag];
        num += a * b;
        denA += a * a;
        denB += b * b;
      }
      final den = sqrt(denA * denB);
      final c = den > 1e-9 ? (num / den) : 0.0;
      corrs[lag] = c;
      if (c > globalBest) {
        globalBest = c;
        globalBestLag = lag;
      }
    }

    if (globalBest < 0.32 || globalBestLag <= 0) {
      _confidence = max(0.0, globalBest.clamp(0.0, 1.0));
      return;
    }

    int chosenLag = globalBestLag;
    double chosenCorr = globalBest;
    final acceptFloor = max(0.32, globalBest * 0.84);
    for (int lag = _minLag + 1; lag < maxLag; lag++) {
      final c = corrs[lag];
      if (c >= acceptFloor && c >= corrs[lag - 1] && c >= corrs[lag + 1]) {
        chosenLag = lag;
        chosenCorr = c;
        break;
      }
    }

    double refinedLag = chosenLag.toDouble();
    if (chosenLag > _minLag && chosenLag < maxLag) {
      final y0 = corrs[chosenLag - 1];
      final y1 = corrs[chosenLag];
      final y2 = corrs[chosenLag + 1];
      final denom = 2.0 * (y0 - 2.0 * y1 + y2);
      if (denom.abs() > 1e-6) {
        refinedLag += ((y0 - y2) / denom).clamp(-0.5, 0.5);
      }
    }

    final rawRpm = (60.0 / (refinedLag * _bucketDt)).clamp(4.0, 25.0);
    _rpm = _rpm <= 0.0 ? rawRpm : (_rpm * 0.72 + rawRpm * 0.28);
    _confidence = chosenCorr.clamp(0.0, 1.0);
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
    _uiPulseTimer = Timer.periodic(const Duration(milliseconds: 80), (_) {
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
