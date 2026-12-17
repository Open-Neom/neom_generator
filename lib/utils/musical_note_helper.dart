import 'dart:math' as math;

/// Objective equal-temperament musical note analysis for a given frequency.
class MusicalNoteMatch {
  final double frequencyHz;
  final double a4ReferenceHz;
  final int midiNumber;
  final int noteIndex;
  final int octave;
  final String angloName;
  final String solfegeName;
  final double exactNoteHz;

  /// Deviation from [exactNoteHz] in cents, in [-50.0, +50.0].
  /// Negative = flat (bemol), positive = sharp (sostenido).
  final double cents;

  /// Period of one full cycle in milliseconds (1000 / frequencyHz).
  final double periodMs;

  /// Approximate acoustic wavelength in air at 20 °C (343 m/s), in cm.
  final double wavelengthCm;

  const MusicalNoteMatch({
    required this.frequencyHz,
    required this.a4ReferenceHz,
    required this.midiNumber,
    required this.noteIndex,
    required this.octave,
    required this.angloName,
    required this.solfegeName,
    required this.exactNoteHz,
    required this.cents,
    required this.periodMs,
    required this.wavelengthCm,
  });

  /// Anglo notation with octave, e.g. `A4`, `C#5`.
  String get label => '$angloName$octave';

  /// Latin/solfege notation with octave, e.g. `La4`, `Do#5`.
  String get solfegeLabel => '$solfegeName$octave';

  /// Combined notation, e.g. `A4 · La4`.
  String get bilingualLabel => '$label · $solfegeLabel';

  /// Within ±5 cents is perceptually in tune for most listeners.
  bool get isInTune => cents.abs() <= 5.0;

  /// Rounded signed cents string, e.g. `0¢`, `+16¢`, `-32¢`.
  String get formattedCents {
    final rounded = cents.round();
    if (rounded == 0) return '0¢';
    return rounded > 0 ? '+$rounded¢' : '$rounded¢';
  }

  /// Higher-precision signed cents string, e.g. `-31.8¢`.
  String get formattedCentsPrecise {
    if (cents.abs() < 0.05) return '0.0¢';
    final sign = cents > 0 ? '+' : '';
    return '$sign${cents.toStringAsFixed(1)}¢';
  }
}

/// Objective amplitude telemetry computed directly from waveform samples.
class OscilloscopeSignalMetrics {
  final double rms;
  final double peak;
  final double peakToPeak;

  /// Root-mean-square level in dBFS, clamped to [-60.0, 0.0].
  final double dbfs;

  const OscilloscopeSignalMetrics({
    required this.rms,
    required this.peak,
    required this.peakToPeak,
    required this.dbfs,
  });

  static const zero = OscilloscopeSignalMetrics(
    rms: 0.0,
    peak: 0.0,
    peakToPeak: 0.0,
    dbfs: -60.0,
  );

  bool get hasSignal => peak > 0.001;
}

/// Pure-Dart acoustic & equal-temperament note utilities for the oscilloscope.
class MusicalNoteHelper {
  MusicalNoteHelper._();

  static const double standardA4 = 440.0;
  static const double verdiA4 = 432.0;
  static const double speedOfSoundCmPerSec = 34300.0;

  static const List<String> angloNotes = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  static const List<String> solfegeNotes = [
    'Do',
    'Do#',
    'Re',
    'Re#',
    'Mi',
    'Fa',
    'Fa#',
    'Sol',
    'Sol#',
    'La',
    'La#',
    'Si',
  ];

  /// Maps [frequencyHz] to its nearest 12-TET musical note relative to [a4ReferenceHz].
  ///
  /// Returns `null` when [frequencyHz] or [a4ReferenceHz] is non-positive,
  /// non-finite, or below MIDI 0 (~8.18 Hz at A4=440 Hz).
  static MusicalNoteMatch? fromFrequency(
    double frequencyHz, {
    double a4ReferenceHz = standardA4,
  }) {
    if (!frequencyHz.isFinite ||
        frequencyHz <= 0 ||
        !a4ReferenceHz.isFinite ||
        a4ReferenceHz <= 0) {
      return null;
    }

    final midiFloat =
        69.0 + 12.0 * (math.log(frequencyHz / a4ReferenceHz) / math.ln2);
    if (!midiFloat.isFinite) return null;

    final midiNumber = midiFloat.round();
    if (midiNumber < 0) return null;

    final noteIndex = midiNumber % 12;
    final octave = (midiNumber ~/ 12) - 1;
    final exactNoteHz =
        a4ReferenceHz * math.pow(2.0, (midiNumber - 69) / 12.0).toDouble();
    final cents =
        (1200.0 * (math.log(frequencyHz / exactNoteHz) / math.ln2))
            .clamp(-50.0, 50.0);

    return MusicalNoteMatch(
      frequencyHz: frequencyHz,
      a4ReferenceHz: a4ReferenceHz,
      midiNumber: midiNumber,
      noteIndex: noteIndex,
      octave: octave,
      angloName: angloNotes[noteIndex],
      solfegeName: solfegeNotes[noteIndex],
      exactNoteHz: exactNoteHz,
      cents: cents,
      periodMs: 1000.0 / frequencyHz,
      wavelengthCm: speedOfSoundCmPerSec / frequencyHz,
    );
  }

  /// Objective frequency-band label for a binaural beat difference in Hz.
  static String eegBandLabel(double beatHz) {
    if (!beatHz.isFinite || beatHz < 0.1) return '';
    final b = beatHz.abs();
    if (b < 4.0) return 'Delta';
    if (b < 8.0) return 'Theta';
    if (b < 12.0) return 'Alpha';
    if (b < 30.0) return 'Beta';
    return 'Gamma';
  }

  /// Horizontal timebase per major division in milliseconds.
  static double msPerDivision({
    required int visibleSamples,
    int sampleRate = 44100,
    int majorDivisions = 4,
  }) {
    if (visibleSamples <= 0 || sampleRate <= 0 || majorDivisions <= 0) {
      return 0.0;
    }
    final totalMs = (visibleSamples / sampleRate) * 1000.0;
    return totalMs / majorDivisions;
  }

  /// Computes RMS, peak, peak-to-peak, and dBFS from normalized [-1, 1] samples.
  static OscilloscopeSignalMetrics computeMetrics(List<double> samples) {
    if (samples.isEmpty) return OscilloscopeSignalMetrics.zero;

    var sumSq = 0.0;
    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    var validCount = 0;

    for (final s in samples) {
      if (!s.isFinite) continue;
      sumSq += s * s;
      if (s < minVal) minVal = s;
      if (s > maxVal) maxVal = s;
      validCount++;
    }

    if (validCount == 0) return OscilloscopeSignalMetrics.zero;

    final rms = math.sqrt(sumSq / validCount);
    final peak = math.max(minVal.abs(), maxVal.abs());
    final peakToPeak = (maxVal - minVal).clamp(0.0, 2.0);
    final dbfs = rms > 1e-6
        ? (20.0 * (math.log(rms) / math.ln10)).clamp(-60.0, 0.0)
        : -60.0;

    return OscilloscopeSignalMetrics(
      rms: rms,
      peak: peak,
      peakToPeak: peakToPeak,
      dbfs: dbfs,
    );
  }

  /// Finds the latest rising zero-crossing start index in a chronologically
  /// ordered buffer so periodic waveforms lock smoothly on the left edge.
  ///
  /// Falls back to the most recent [visibleSamples] window when no clear
  /// rising crossing exists (e.g. silence or very low frequency).
  static int findRisingZeroCrossing(
    List<double> orderedSamples,
    int visibleSamples, {
    double minSlope = 0.001,
  }) {
    final len = orderedSamples.length;
    if (len == 0 || visibleSamples >= len) return 0;

    final maxStart = len - visibleSamples;
    // Search backward from maxStart so we lock to the freshest stable cycle.
    for (var i = maxStart; i >= 1; i--) {
      final prev = orderedSamples[i - 1];
      final curr = orderedSamples[i];
      if (prev <= 0.0 && curr > 0.0 && (curr - prev) >= minSlope) {
        return i;
      }
    }
    return maxStart;
  }

  /// Returns a chronologically ordered copy of a circular buffer.
  ///
  /// When [writeIndex] is out of bounds (`< 0` or `>= buffer.length`), returns
  /// a shallow copy of [buffer] in its existing order.
  static List<double> unwrapCircularBuffer(
    List<double> buffer,
    int writeIndex,
  ) {
    final len = buffer.length;
    if (len == 0) return const [];
    if (writeIndex < 0 || writeIndex >= len) {
      return List<double>.of(buffer, growable: false);
    }
    final ordered = List<double>.filled(len, 0.0, growable: false);
    final tailLen = len - writeIndex;
    for (var i = 0; i < tailLen; i++) {
      ordered[i] = buffer[writeIndex + i];
    }
    for (var i = 0; i < writeIndex; i++) {
      ordered[tailLen + i] = buffer[i];
    }
    return ordered;
  }
}
