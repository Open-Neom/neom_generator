import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:neom_core/domain/model/neom_visual_state.dart';
import 'package:neom_core/domain/use_cases/neom_audio_visual_signal.dart';
import 'package:sint/sint.dart';

import '../utils/constants/generator_translation_constants.dart';
import '../utils/enums/eeg_band.dart';

class NeomFrequencyPainterEngine extends ChangeNotifier
    implements NeomAudioSessionSignal {
  NeomVisualState _state = NeomVisualState.zero();

  /// Sampled by experiences on their own lifecycle-aware visual clock. Audio
  /// telemetry does not notify widgets once per sample or require this painter
  /// to have a visible Ticker.
  NeomAudioSessionSnapshot Function()? audioSessionReader;
  bool _disposed = false;

  @override
  NeomAudioSessionSnapshot get audioSession =>
      audioSessionReader?.call() ?? const NeomAudioSessionSnapshot();

  /// Playback transitions must reach a paused experience's status HUD too.
  /// This is called only on Start/Stop, never from the per-sample loop.
  void notifySessionChange() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    audioSessionReader = null;
    _disposed = true;
    super.dispose();
  }

  /// Opt in when a UI ticker owns visual updates. Audio buffers continue to
  /// feed samples/phases, but cannot trigger extra repaints between frames.
  bool frameDrivenVisuals = false;
  bool visualUpdatesEnabled = true;

  double visualAmplitudeBase = 0.12;
  double visualAmplitudeMax = 0.45;

  double _smooth({
    required double current,
    required double target,
    required double factor,
    double snapThreshold = 0.02,
  }) {
    if ((target - current).abs() < snapThreshold) {
      return target;
    }
    return current + (target - current) * factor;
  }

  void updateFromAudio({
    required double phase,
    required double amplitude,
    required double pan,
    required double breath,
    required double modulation,
    required double neuro,
    required double frequency,
    bool isVisualFrame = false,
  }) {
    if (!visualUpdatesEnabled || (frameDrivenVisuals && !isVisualFrame)) return;
    _state = NeomVisualState(
      frequency: _normalizeFrequency(frequency),
      phase: _smooth(current: _state.phase, target: phase, factor: 0.2),
      pan: _smooth(current: _state.pan, target: pan, factor: 0.25),
      modulation: _smooth(
        current: _state.modulation,
        target: modulation,
        factor: 0.2,
      ),
      amplitude: _smooth(
        current: _state.amplitude,
        target: amplitude,
        factor: smoothAmp,
      ),
      breath: _smooth(
        current: _state.breath,
        target: breath,
        factor: smoothBreath,
      ),
      neuro: _smooth(current: _state.neuro, target: neuro, factor: smoothNeuro),
    );

    notifyListeners();
  }

  /// -------- SALIDAS PARA EL PAINTER --------

  @override
  double get visualPhase => _state.phase + _state.modulation * pi * 0.5;

  @override
  double get glowIntensity =>
      _clamp01((_state.modulation + _state.neuro) * 0.5);

  @override
  double get waveHeight {
    final amp =
        (_state.amplitude * 0.75) +
        (_state.breath * 0.2) +
        (_state.neuro * 0.15);

    return amp.clamp(0.0, 1.0) * visualAmplitudeMax;
  }

  @override
  double get waveStretch {
    // Grave → ondas largas | Agudo → ondas cortas
    return lerpDouble(0.5, 5, _state.frequency)! +
        (_state.neuro * 0.3) +
        (_state.modulation * 0.2);
  }

  double get horizontalDrift => _clamp01(_state.pan * 0.5);

  @override
  double get breathPulse => _clamp01(sin(_state.breath * pi).abs());

  double _clamp01(double v) {
    if (v.isNaN || v.isInfinite) return 0.0;
    return v.clamp(0.0, 1.0);
  }

  double _normalizeFrequency(double f) {
    const double minF = 40.0;
    const double maxF = 1500.0;

    final double norm = (log(f) - log(minF)) / (log(maxF) - log(minF));

    return norm.clamp(0.0, 1.0);
  }

  double smoothAmp = 0.35;
  double smoothBreath = 0.15;
  double smoothNeuro = 0.12;

  void setSmoothingProfile({
    required double amplitude,
    required double breath,
    required double neuro,
  }) {
    smoothAmp = amplitude;
    smoothBreath = breath;
    smoothNeuro = neuro;
  }

  /// Public method to notify listeners from outside the class
  void notifyVisualUpdate() {
    if (visualUpdatesEnabled) notifyListeners();
  }

  double _binauralPhase = 0.0;
  double _binauralBeat = 0.0;

  void tickBinaural(double beatHz, double dt) {
    if (!beatHz.isFinite || beatHz <= 0) {
      _binauralBeat = 0;
      _binauralPhase = 0;
      return;
    }

    _binauralBeat = beatHz;
    _binauralPhase += dt * beatHz * 2 * pi * 0.25; // lento, perceptual
    _binauralPhase %= (2 * pi);

    // Deliberately silent: this runs once per audio sample (44 100 times a
    // second), while the scope is already repainted by the Ticker in
    // NeomGeneratorController at frame rate. Notifying here queued ~735
    // rebuilds for every frame that could actually be drawn.
  }

  @override
  double get binauralPhase => _binauralPhase;

  // =========================
  // 🔬 OSCILLOSCOPE BUFFER
  // =========================
  static const int bufferSize = 512;
  final List<double> _samples = List.filled(bufferSize, 0.0, growable: false);
  final List<double> _leftSamples = List.filled(bufferSize, 0.0, growable: false);
  final List<double> _rightSamples = List.filled(bufferSize, 0.0, growable: false);
  int _writeIndex = 0;
  bool _hasStereoSamples = false;

  List<double> get samples => _samples;
  List<double> get leftSamples => _leftSamples;
  List<double> get rightSamples => _rightSamples;

  /// Current ring-buffer write pointer (index of oldest sample).
  int get writeIndex => _writeIndex;

  /// True once stereo L/R samples have been pushed via [pushSample].
  bool get hasStereoSamples => _hasStereoSamples;

  /// Increments on every sample written.
  ///
  /// The buffer is reused in place, so `samples` is always the same List
  /// instance and comparing it in `shouldRepaint` can never detect a change.
  /// Comparing this instead does.
  int get sampleRevision => _sampleRevision;
  int _sampleRevision = 0;

  void pushSample(double value, {double? left, double? right}) {
    final safeMix = value.isFinite ? value.clamp(-1.0, 1.0) : 0.0;
    _samples[_writeIndex] = safeMix;
    if (left != null && right != null) {
      _leftSamples[_writeIndex] = left.isFinite ? left.clamp(-1.0, 1.0) : 0.0;
      _rightSamples[_writeIndex] = right.isFinite ? right.clamp(-1.0, 1.0) : 0.0;
      _hasStereoSamples = true;
    } else {
      _leftSamples[_writeIndex] = safeMix;
      _rightSamples[_writeIndex] = safeMix;
    }
    _writeIndex = (_writeIndex + 1) % bufferSize;
    _sampleRevision++;
  }

  /// Zero-allocation chronological sample access (0 = oldest, bufferSize-1 = newest).
  double sampleAtOrdered(int index) => _samples[(_writeIndex + index) % bufferSize];

  double leftSampleAtOrdered(int index) =>
      _leftSamples[(_writeIndex + index) % bufferSize];

  double rightSampleAtOrdered(int index) =>
      _rightSamples[(_writeIndex + index) % bufferSize];

  /// Chronologically ordered snapshot (oldest → newest) eliminating the ring seam.
  List<double> copyOrderedSamples() => _copyOrdered(_samples);
  List<double> copyOrderedLeftSamples() => _copyOrdered(_leftSamples);
  List<double> copyOrderedRightSamples() => _copyOrdered(_rightSamples);

  List<double> _copyOrdered(List<double> ring) {
    final out = List<double>.filled(bufferSize, 0.0, growable: false);
    final idx = _writeIndex;
    final tail = bufferSize - idx;
    for (var i = 0; i < tail; i++) {
      out[i] = ring[idx + i];
    }
    for (var i = 0; i < idx; i++) {
      out[tail + i] = ring[i];
    }
    return out;
  }

  double _phaseL = 0.0;
  double _phaseR = 0.0;

  void updatePhases({required double phaseL, required double phaseR}) {
    _phaseL = phaseL;
    _phaseR = phaseR;
  }

  double get phaseL => _phaseL;
  double get phaseR => _phaseR;
  double get lissajousX => sin(_phaseL);
  double get lissajousY => sin(_phaseR);

  EEGband get eegBand {
    final b = _binauralBeat.abs();

    if (b < 4) return EEGband.delta;
    if (b < 8) return EEGband.theta;
    if (b < 12) return EEGband.alpha;
    if (b < 30) return EEGband.beta;
    return EEGband.gamma;
  }

  Color get eegColor {
    switch (eegBand) {
      case EEGband.delta:
        return const Color(0xFF4B0082); // índigo
      case EEGband.theta:
        return const Color(0xFF6A5ACD); // violeta
      case EEGband.alpha:
        return const Color(0xFF00CED1); // cian
      case EEGband.beta:
        return const Color(0xFFFFA500); // ámbar
      case EEGband.gamma:
        return const Color(0xFFFF4500); // rojo
    }
  }

  @override
  double get hemisphericCoherence {
    final diff = (_phaseL - _phaseR).abs();
    return cos(diff).abs().clamp(0.0, 1.0);
  }
}

Widget coherenceMeter(NeomFrequencyPainterEngine engine) {
  final c = engine.hemisphericCoherence;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              GeneratorTranslationConstants.hemisfericCoherence.tr
                  .toUpperCase(),
              style: TextStyle(
                color: Colors.white54,
                fontSize: 10,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: GeneratorTranslationConstants.coherenceDisclaimer.tr,
            preferBelow: true,
            child: Icon(Icons.info_outline, size: 12, color: Colors.white24),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: c,
          minHeight: 6,
          backgroundColor: Colors.white10,
          valueColor: AlwaysStoppedAnimation<Color>(
            Color.lerp(Colors.redAccent, Colors.greenAccent, c)!,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        "${(c * 100).toStringAsFixed(1)} %",
        style: const TextStyle(
          fontFamily: 'Courier',
          fontSize: 12,
          color: Colors.white,
        ),
      ),
    ],
  );
}
