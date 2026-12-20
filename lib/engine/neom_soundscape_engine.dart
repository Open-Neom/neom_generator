import 'dart:math';
import 'dart:typed_data';

import 'audio/neom_wav_sample_loader.dart';

/// Seed mantra / vocal formant profile for the real-time Omming synthesizer.
enum NeomMantraVoice {
  none,
  om,
  lam,
  vam,
  ram,
  yam,
  ham,
  aum;

  String get glyph => switch (this) {
    NeomMantraVoice.none => '◌',
    NeomMantraVoice.om => 'ॐ',
    NeomMantraVoice.lam => 'लं',
    NeomMantraVoice.vam => 'वं',
    NeomMantraVoice.ram => 'रं',
    NeomMantraVoice.yam => 'यं',
    NeomMantraVoice.ham => 'हं',
    NeomMantraVoice.aum => 'ॐ',
  };

  String get label => switch (this) {
    NeomMantraVoice.none => 'Off',
    NeomMantraVoice.om => 'OM',
    NeomMantraVoice.lam => 'LAM',
    NeomMantraVoice.vam => 'VAM',
    NeomMantraVoice.ram => 'RAM',
    NeomMantraVoice.yam => 'YAM',
    NeomMantraVoice.ham => 'HAM',
    NeomMantraVoice.aum => 'AUM',
  };

  /// Opening vowel formants (F1, F2, F3) in Hz.
  (double, double, double) get openFormants => switch (this) {
    NeomMantraVoice.om => (580.0, 920.0, 2450.0),   // Warm "O"
    NeomMantraVoice.lam => (740.0, 1180.0, 2520.0), // Grounded "LA"
    NeomMantraVoice.vam => (660.0, 1020.0, 2460.0), // Flowing "VA"
    NeomMantraVoice.ram => (780.0, 1280.0, 2600.0), // Bright solar "RA"
    NeomMantraVoice.yam => (620.0, 1480.0, 2560.0), // Heart "YA"
    NeomMantraVoice.ham => (690.0, 1140.0, 2490.0), // Airy "HA"
    NeomMantraVoice.aum => (730.0, 1090.0, 2440.0), // Classic "AA -> OO -> MM"
    NeomMantraVoice.none => (500.0, 1000.0, 2400.0),
  };

  /// Mid sustain vowel formants (F1, F2, F3) in Hz.
  (double, double, double) get midFormants => switch (this) {
    NeomMantraVoice.om => (430.0, 780.0, 2400.0),
    NeomMantraVoice.lam => (540.0, 940.0, 2420.0),
    NeomMantraVoice.vam => (460.0, 840.0, 2380.0),
    NeomMantraVoice.ram => (590.0, 1060.0, 2480.0),
    NeomMantraVoice.yam => (490.0, 1080.0, 2440.0),
    NeomMantraVoice.ham => (470.0, 880.0, 2400.0),
    NeomMantraVoice.aum => (420.0, 760.0, 2380.0),
    NeomMantraVoice.none => (450.0, 850.0, 2400.0),
  };

  /// Closing nasal humming "MMM" resonance formants (F1, F2, F3) in Hz.
  (double, double, double) get nasalFormants => const (265.0, 1020.0, 2240.0);
}

/// Continuous atmospheric background texture blended behind the carrier.
enum NeomAtmosphereType {
  none,
  cosmicWind,
  softRain,
  oceanBreath,
  deepEther;

  String label(String lang) => switch (this) {
    NeomAtmosphereType.none => lang == 'es' ? 'Sin ambiente' : 'No ambience',
    NeomAtmosphereType.cosmicWind =>
      lang == 'es' ? 'Viento Cósmico' : 'Cosmic Wind',
    NeomAtmosphereType.softRain => lang == 'es' ? 'Lluvia Suave' : 'Soft Rain',
    NeomAtmosphereType.oceanBreath =>
      lang == 'es' ? 'Océano Lento' : 'Ocean Breath',
    NeomAtmosphereType.deepEther =>
      lang == 'es' ? 'Éter Profundo' : 'Deep Ether',
  };
}

/// Periodic / on-demand organic instrument layer (bundled WAV + DSP fallback).
enum NeomInstrumentType {
  none,
  tibetanGong,
  singingBowl,
  etherealFlute,
  windChimes;

  String label(String lang) => switch (this) {
    NeomInstrumentType.none => lang == 'es' ? 'Sin instrumento' : 'No instrument',
    NeomInstrumentType.tibetanGong =>
      lang == 'es' ? 'Gong Tibetano' : 'Tibetan Gong',
    NeomInstrumentType.singingBowl =>
      lang == 'es' ? 'Cuenco Tibetano' : 'Singing Bowl',
    NeomInstrumentType.etherealFlute =>
      lang == 'es' ? 'Flauta Bansuri' : 'Bansuri Flute',
    NeomInstrumentType.windChimes =>
      lang == 'es' ? 'Campanas de Viento' : 'Wind Chimes',
  };
}

/// Selectable harmonic drone/pad layer locked dynamically to the root frequency.
enum NeomHarmonicPadType {
  none,
  tanpura,
  subOctave,
  etherealChoir,
  crystalFifth;

  String label(String lang) => switch (this) {
    NeomHarmonicPadType.none => lang == 'es' ? 'Sin armónicos' : 'No harmonics',
    NeomHarmonicPadType.tanpura => 'Tanpura 3:2',
    NeomHarmonicPadType.subOctave =>
      lang == 'es' ? 'Sub-Octava' : 'Sub-Octave',
    NeomHarmonicPadType.etherealChoir =>
      lang == 'es' ? 'Coro Etéreo' : 'Ethereal Pad',
    NeomHarmonicPadType.crystalFifth =>
      lang == 'es' ? 'Cristal Armónico' : 'Crystal Halo',
  };
}

/// Organic grounding rhythm / somatic pulse layer.
enum NeomOrganicPulseType {
  none,
  heartbeat,
  shamanicDrum,
  breathWave;

  String label(String lang) => switch (this) {
    NeomOrganicPulseType.none => lang == 'es' ? 'Sin pulso' : 'No pulse',
    NeomOrganicPulseType.heartbeat =>
      lang == 'es' ? 'Latido 60 BPM' : '60 BPM Heartbeat',
    NeomOrganicPulseType.shamanicDrum =>
      lang == 'es' ? 'Tambor Chamánico' : 'Shamanic Drum',
    NeomOrganicPulseType.breathWave =>
      lang == 'es' ? 'Ola Respiratoria' : 'Breath Wave',
  };
}

/// Spatial acoustic & nature micro-accent layer.
enum NeomSparkleLayerType {
  none,
  caveDrops,
  starlight,
  nightForest,
  warmFire;

  String label(String lang) => switch (this) {
    NeomSparkleLayerType.none => lang == 'es' ? 'Sin textura' : 'No texture',
    NeomSparkleLayerType.caveDrops =>
      lang == 'es' ? 'Gotas de Cueva' : 'Cave Drops',
    NeomSparkleLayerType.starlight =>
      lang == 'es' ? 'Brillo Estelar' : 'Starlight',
    NeomSparkleLayerType.nightForest =>
      lang == 'es' ? 'Bosque Nocturno' : 'Night Forest',
    NeomSparkleLayerType.warmFire =>
      lang == 'es' ? 'Hoguera Suave' : 'Warm Hearth',
  };
}

/// Immutable telemetry snapshot pushed to UI painters (e.g. Mandala Vortex)
/// so visuals breathe with the Omming chant and ripple on every Gong / Flute hit.
class NeomSoundscapeSnapshot {
  final bool enabled;
  final double ommingLevel;
  final double ommingCyclePhase;
  final double instrumentPulse;
  final double airLevel;
  final double loopLevel;
  final int activeLoopCount;
  final double droneMix;
  final double ommingMix;
  final double airMix;
  final double instrumentMix;
  final double loopMix;
  final NeomMantraVoice mantra;
  final NeomAtmosphereType atmosphere;
  final NeomInstrumentType instrument;

  const NeomSoundscapeSnapshot({
    this.enabled = false,
    this.ommingLevel = 0.0,
    this.ommingCyclePhase = 0.0,
    this.instrumentPulse = 0.0,
    this.airLevel = 0.0,
    this.loopLevel = 0.0,
    this.activeLoopCount = 0,
    this.droneMix = 0.72,
    this.ommingMix = 0.62,
    this.airMix = 0.35,
    this.instrumentMix = 0.55,
    this.loopMix = 0.85,
    this.mantra = NeomMantraVoice.om,
    this.atmosphere = NeomAtmosphereType.cosmicWind,
    this.instrument = NeomInstrumentType.tibetanGong,
  });
}

/// User-recorded or imported audio loop track (voice, mantra, acoustic bowl,
/// flute, guitar, etc.) seamlessly looped and blended in real time inside
/// [NeomSoundscapeEngine] — and automatically included in offline exports.
class NeomLoopTrack {
  final String id;
  final String name;
  final NeomAudioSample sample;
  double volume;
  double pan; // -1.0 left .. 0.0 center .. +1.0 right
  double speed; // 0.5 .. 2.0 playback speed/pitch ratio
  bool muted;
  bool reverbSend;

  double _readPos = 0.0;

  NeomLoopTrack({
    required this.id,
    required this.name,
    required this.sample,
    this.volume = 0.85,
    this.pan = 0.0,
    this.speed = 1.0,
    this.muted = false,
    this.reverbSend = true,
  });

  double get durationSeconds =>
      sample.durationSeconds / speed.clamp(0.5, 2.0);

  double get progress =>
      sample.length > 0 ? (_readPos / sample.length).clamp(0.0, 1.0) : 0.0;

  void resetPosition() => _readPos = 0.0;

  /// Reads the next linearly interpolated mono sample and wraps circularly.
  double nextMono(double outputSampleRate) {
    if (muted || sample.length < 2 || volume <= 0.001) return 0.0;
    final len = sample.length;
    final idx = _readPos.floor() % len;
    final nextIdx = (idx + 1) % len;
    final frac = _readPos - _readPos.floor();
    final v = sample.samples[idx] * (1.0 - frac) + sample.samples[nextIdx] * frac;

    final step = (sample.sampleRate / outputSampleRate) * speed.clamp(0.5, 2.0);
    _readPos += step;
    if (_readPos >= len) _readPos -= len * (_readPos ~/ len);
    return v * volume.clamp(0.0, 1.2);
  }

  /// Creates an independent playhead copy sharing the immutable PCM buffer.
  NeomLoopTrack cloneForOffline() => NeomLoopTrack(
    id: id,
    name: name,
    sample: sample,
    volume: volume,
    pan: pan,
    speed: speed,
    muted: muted,
    reverbSend: reverbSend,
  );
}

/// Lightweight 2-pole constant-peak-gain bandpass resonator for vocal formants
/// and atmospheric air shaping. Zero allocations during audio rendering.
class _BiquadBandpass {
  double _b0 = 0.0;
  double _a1 = 0.0;
  double _a2 = 0.0;
  double _x1 = 0.0;
  double _x2 = 0.0;
  double _y1 = 0.0;
  double _y2 = 0.0;

  void configure(double freqHz, double q, double sampleRate) {
    final safeF = freqHz.clamp(40.0, sampleRate * 0.42);
    final safeQ = q.clamp(0.4, 24.0);
    final w0 = 2.0 * pi * safeF / sampleRate;
    final sinW = sin(w0);
    final cosW = cos(w0);
    final alpha = sinW / (2.0 * safeQ);
    final a0 = 1.0 + alpha;
    // Constant 0 dB peak gain at center frequency: b0 = alpha * Q = sinW / 2.
    // Using alpha directly yields a smooth constant-skirt response that keeps
    // vocal formants warm and naturally balanced without harsh resonance peaks.
    _b0 = (sinW * 0.5) / a0;
    _a1 = (-2.0 * cosW) / a0;
    _a2 = (1.0 - alpha) / a0;
  }

  double process(double x) {
    final y = _b0 * (x - _x2) - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y.isFinite ? y : 0.0;
    return _y1;
  }

  void reset() {
    _x1 = 0.0;
    _x2 = 0.0;
    _y1 = 0.0;
    _y2 = 0.0;
  }
}

/// Single polyphonic instrument voice supporting either a bundled PCM WAV
/// sample (linearly resampled & pitch-locked) OR a zero-dependency physical
/// modeling DSP fallback.
class _InstrumentVoice {
  bool active = false;
  NeomInstrumentType type = NeomInstrumentType.none;
  NeomAudioSample? sample;
  double samplePos = 0.0;
  double sampleStep = 1.0;
  double gain = 1.0;
  double panL = 0.707;
  double panR = 0.707;

  // DSP fallback state (modal / breath synthesis when sample is not loaded)
  double elapsedSec = 0.0;
  double durationSec = 5.0;
  double baseHz = 136.1;
  double phase1 = 0.0;
  double phase2 = 0.0;
  double phase3 = 0.0;
  double phase4 = 0.0;

  void triggerSample({
    required NeomInstrumentType type,
    required NeomAudioSample sample,
    required double playbackRate,
    required double pan,
    double gain = 1.0,
  }) {
    active = true;
    this.type = type;
    this.sample = sample;
    samplePos = 0.0;
    sampleStep = playbackRate.clamp(0.45, 2.2);
    this.gain = gain;
    final angle = ((pan.clamp(-1.0, 1.0) + 1.0) * 0.25) * pi;
    panL = cos(angle);
    panR = sin(angle);
    elapsedSec = 0.0;
  }

  void triggerDsp({
    required NeomInstrumentType type,
    required double baseHz,
    required double pan,
    double gain = 1.0,
  }) {
    active = true;
    this.type = type;
    sample = null;
    this.baseHz = baseHz.clamp(55.0, 1600.0);
    elapsedSec = 0.0;
    durationSec = switch (type) {
      NeomInstrumentType.tibetanGong => 6.0,
      NeomInstrumentType.singingBowl => 5.0,
      NeomInstrumentType.etherealFlute => 4.2,
      NeomInstrumentType.windChimes => 3.5,
      NeomInstrumentType.none => 0.1,
    };
    phase1 = 0.0;
    phase2 = 0.0;
    phase3 = 0.0;
    phase4 = 0.0;
    this.gain = gain;
    final angle = ((pan.clamp(-1.0, 1.0) + 1.0) * 0.25) * pi;
    panL = cos(angle);
    panR = sin(angle);
  }

  double nextMono(double sampleRate) {
    if (!active) return 0.0;
    final s = sample;
    if (s != null) {
      final idx = samplePos.floor();
      if (idx >= s.length - 1) {
        active = false;
        return 0.0;
      }
      final frac = samplePos - idx;
      final out = s.samples[idx] * (1.0 - frac) + s.samples[idx + 1] * frac;
      samplePos += sampleStep;
      return out * gain;
    }

    // Pure-Dart physical-modeling fallback (always sounds warm & musical)
    final dt = 1.0 / sampleRate;
    elapsedSec += dt;
    if (elapsedSec >= durationSec) {
      active = false;
      return 0.0;
    }
    final t = elapsedSec;
    const twoPi = 2.0 * pi;
    final tailFade = t > durationSec - 0.5
        ? ((durationSec - t) / 0.5).clamp(0.0, 1.0)
        : 1.0;

    switch (type) {
      case NeomInstrumentType.tibetanGong:
        final f = baseHz;
        phase1 += twoPi * f * dt;
        phase2 += twoPi * (f * 1.503) * dt;
        phase3 += twoPi * (f * 2.412) * dt;
        phase4 += twoPi * (f * 3.628) * dt;
        final swell = 1.0 - exp(-t * 4.5);
        final v =
            sin(phase1) * exp(-t * 0.42) * swell +
            0.55 * sin(phase2) * exp(-t * 0.58) * swell +
            0.35 * sin(phase3) * exp(-t * 0.85) +
            0.22 * sin(phase4) * exp(-t * 1.25);
        return v * 0.42 * tailFade * gain;

      case NeomInstrumentType.singingBowl:
        final f = baseHz;
        phase1 += twoPi * f * dt;
        phase2 += twoPi * (f + 1.4) * dt;
        phase3 += twoPi * (f * 2.756) * dt;
        phase4 += twoPi * (f * 5.404) * dt;
        final att = 1.0 - exp(-t * 60.0);
        final v =
            (sin(phase1) + 0.85 * sin(phase2)) * 0.5 * exp(-t * 0.5) +
            0.42 * sin(phase3) * exp(-t * 0.78) +
            0.18 * sin(phase4) * exp(-t * 1.25);
        return v * att * 0.52 * tailFade * gain;

      case NeomInstrumentType.etherealFlute:
        final vib = 1.0 + 0.005 * sin(twoPi * 4.5 * t);
        final f = baseHz * vib;
        phase1 += twoPi * f * dt;
        phase2 += twoPi * (f * 2.0) * dt;
        final env = t < 0.45
            ? sin((t / 0.45) * pi * 0.5)
            : exp(-(t - 0.45) * 0.65);
        final v = sin(phase1) + 0.25 * sin(phase2);
        return v * env * 0.48 * tailFade * gain;

      case NeomInstrumentType.windChimes:
        final f = baseHz * 2.0;
        phase1 += twoPi * f * dt;
        phase2 += twoPi * (f * 1.5) * dt;
        phase3 += twoPi * (f * 2.756) * dt;
        final att = 1.0 - exp(-t * 180.0);
        final v =
            sin(phase1) * exp(-t * 1.1) +
            0.6 * sin(phase2) * exp(-t * 1.4) +
            0.25 * sin(phase3) * exp(-t * 2.2);
        return v * att * 0.40 * tailFade * gain;

      case NeomInstrumentType.none:
        active = false;
        return 0.0;
    }
  }

  void reset() {
    active = false;
    sample = null;
    samplePos = 0.0;
    elapsedSec = 0.0;
  }
}

/// Real-time hybrid meditation soundscape engine mixed directly into
/// [NeomSineEngine]'s stereo PCM stream (44.1 kHz).
///
/// Combines 4 independently adjustable layers locked harmonically to any
/// live carrier frequency:
/// 1. **Background Binaural Drone + Harmonic Pad** ([droneMix], [droneWarmth])
/// 2. **Real-time Vocal "Omming" / Seed Mantra Formant Choir** ([ommingMix], [mantra], [ommingCycleSeconds])
/// 3. **Continuous Atmosphere Bed** ([airMix], [atmosphere] — hybrid WAV loop + swept stereo pink/brown DSP)
/// 4. **Periodic & On-Demand Instruments** ([instrumentMix], [instrument], [instrumentIntervalSeconds] —
///    hybrid bundled WAV samples pitch-locked to the carrier + DSP physical modeling fallback)
///
/// Defaults to [enabled] = `false` so existing Cámara Neom sessions and
/// recorded Incienso replays stay byte-for-byte identical.
class NeomSoundscapeEngine {
  bool enabled = false;

  // ─── Layer Mix Levels (0.0 .. 1.0) ───
  double droneMix = 0.72;
  double droneWarmth = 0.42;
  double ommingMix = 0.62;
  double airMix = 0.35;
  double instrumentMix = 0.55;
  double harmonicMix = 0.0;
  double pulseMix = 0.0;
  double sparkleMix = 0.0;
  double loopMix = 0.85;

  // ─── User Voice / Sound Looper Tracks (up to 4 simultaneous layers) ───
  static const int maxLoopTracks = 4;
  final List<NeomLoopTrack> _loopTracks = [];
  List<NeomLoopTrack> get loopTracks => List.unmodifiable(_loopTracks);

  /// Adds a recorded or imported loop track (auto-spreading stereo pan).
  NeomLoopTrack addLoopTrack({
    required String name,
    required NeomAudioSample sample,
    double volume = 0.85,
    double? pan,
    double speed = 1.0,
    bool reverbSend = true,
  }) {
    if (_loopTracks.length >= maxLoopTracks) {
      _loopTracks.removeAt(0);
    }
    const defaultPans = [0.0, -0.26, 0.26, 0.0];
    final assignedPan =
        pan ?? defaultPans[_loopTracks.length % defaultPans.length];
    final track = NeomLoopTrack(
      id: 'loop_${DateTime.now().microsecondsSinceEpoch}_${_loopTracks.length}',
      name: name,
      sample: sample,
      volume: volume,
      pan: assignedPan,
      speed: speed,
      reverbSend: reverbSend,
    );
    _loopTracks.add(track);
    return track;
  }

  void removeLoopTrack(String id) {
    _loopTracks.removeWhere((t) => t.id == id);
  }

  void clearLoopTracks() {
    _loopTracks.clear();
    _currentLoopLevel = 0.0;
  }

  /// Processes raw recorded mono PCM samples into a seamless, click-free,
  /// DC-removed, normalized circular loop ready for infinite playback.
  static NeomAudioSample buildSeamlessLoopSample(
    Float32List rawSamples, {
    required int sampleRate,
    double crossfadeSeconds = 0.30,
  }) {
    if (rawSamples.length < 64) {
      return NeomAudioSample(
        samples: Float32List.fromList(rawSamples),
        sampleRate: sampleRate,
      );
    }

    // 1. Remove DC offset & find peak
    double mean = 0.0;
    for (int i = 0; i < rawSamples.length; i++) {
      mean += rawSamples[i];
    }
    mean /= rawSamples.length;

    // 2. Trim dead silence at edges (< -44 dB) keeping a 60 ms breathing margin
    const silenceThreshold = 0.006;
    final margin = (sampleRate * 0.06).round();
    int start = 0;
    while (start < rawSamples.length - 1 &&
        (rawSamples[start] - mean).abs() < silenceThreshold) {
      start++;
    }
    int end = rawSamples.length - 1;
    while (end > start && (rawSamples[end] - mean).abs() < silenceThreshold) {
      end--;
    }
    start = max(0, start - margin);
    end = min(rawSamples.length - 1, end + margin);

    // If audio was essentially silent, keep full recording as-is
    if (end - start < sampleRate ~/ 4) {
      start = 0;
      end = rawSamples.length - 1;
    }

    final trimmedLen = end - start + 1;
    final work = Float32List(trimmedLen);
    double peak = 0.0;
    for (int i = 0; i < trimmedLen; i++) {
      final v = rawSamples[start + i] - mean;
      work[i] = v;
      final a = v.abs();
      if (a > peak) peak = a;
    }

    // Gentle normalization (cap boost at 10x so room floor noise isn't over-amplified)
    final normGain = peak > 1e-5 ? min(0.84 / peak, 10.0) : 1.0;
    for (int i = 0; i < trimmedLen; i++) {
      work[i] = (work[i] * normGain).clamp(-1.0, 1.0);
    }

    // 3. Equal-power circular crossfade so loop seam has zero pop/click
    final desiredFade = (sampleRate * crossfadeSeconds).round();
    final overlap = min(desiredFade, trimmedLen ~/ 5);
    if (overlap < 16 || trimmedLen - overlap < 64) {
      return NeomAudioSample(samples: work, sampleRate: sampleRate);
    }

    final outLen = trimmedLen - overlap;
    final seamless = Float32List(outLen);
    for (int i = 0; i < outLen; i++) {
      if (i < overlap) {
        final u = i / overlap;
        final gIn = sin(u * pi * 0.5);
        final gOut = cos(u * pi * 0.5);
        seamless[i] = (work[i] * gIn + work[outLen + i] * gOut).clamp(-1.0, 1.0);
      } else {
        seamless[i] = work[i];
      }
    }

    return NeomAudioSample(samples: seamless, sampleRate: sampleRate);
  }

  /// Creates an isolated offline clone sharing immutable PCM sample buffers
  /// so multi-minute WAV export never touches or glitches live audio playback.
  NeomSoundscapeEngine cloneForOfflineExport() {
    final copy = NeomSoundscapeEngine()
      ..enabled = enabled
      ..droneMix = droneMix
      ..droneWarmth = droneWarmth
      ..ommingMix = ommingMix
      ..airMix = airMix
      ..instrumentMix = instrumentMix
      ..harmonicMix = harmonicMix
      ..pulseMix = pulseMix
      ..sparkleMix = sparkleMix
      ..loopMix = loopMix
      ..mantra = mantra
      ..atmosphere = atmosphere
      ..instrument = instrument
      ..harmonicPad = harmonicPad
      ..organicPulse = organicPulse
      ..sparkleLayer = sparkleLayer
      ..ommingCycleSeconds = ommingCycleSeconds
      ..instrumentIntervalSeconds = instrumentIntervalSeconds;

    _instrumentSamples.forEach((k, v) => copy._instrumentSamples[k] = v);
    copy._ambientAirSample = _ambientAirSample;
    for (final track in _loopTracks) {
      copy._loopTracks.add(track.cloneForOffline());
    }
    return copy;
  }

  // ─── Layer Profiles ───
  NeomMantraVoice mantra = NeomMantraVoice.om;
  NeomAtmosphereType atmosphere = NeomAtmosphereType.cosmicWind;
  NeomInstrumentType instrument = NeomInstrumentType.tibetanGong;
  NeomHarmonicPadType harmonicPad = NeomHarmonicPadType.none;
  NeomOrganicPulseType organicPulse = NeomOrganicPulseType.none;
  NeomSparkleLayerType sparkleLayer = NeomSparkleLayerType.none;

  /// Full breath cycle duration for Omming (chant + quiet breath pause).
  double ommingCycleSeconds = 10.5;

  /// Average interval in seconds between automatic Gong / Bowl / Flute entries.
  double instrumentIntervalSeconds = 14.0;

  // ─── Registered Hybrid Default Samples ───
  final Map<NeomInstrumentType, NeomAudioSample> _instrumentSamples = {};
  NeomAudioSample? _ambientAirSample;
  bool _assetsRequested = false;
  Future<void>? _assetLoadFuture;

  bool get hasLoadedAssets =>
      _instrumentSamples.isNotEmpty || _ambientAirSample != null;

  /// Loads the bundled default meditation WAV assets lazily once.
  Future<void> ensureDefaultAssetsLoaded() {
    if (_assetsRequested && _assetLoadFuture != null) return _assetLoadFuture!;
    _assetsRequested = true;
    _assetLoadFuture = NeomWavSampleLoader.loadDefaultBundle().then((bundle) {
      if (bundle['gong'] != null) {
        _instrumentSamples[NeomInstrumentType.tibetanGong] = bundle['gong']!;
      }
      if (bundle['bowl'] != null) {
        _instrumentSamples[NeomInstrumentType.singingBowl] = bundle['bowl']!;
      }
      if (bundle['flute'] != null) {
        _instrumentSamples[NeomInstrumentType.etherealFlute] = bundle['flute']!;
      }
      if (bundle['chimes'] != null) {
        _instrumentSamples[NeomInstrumentType.windChimes] = bundle['chimes']!;
      }
      if (bundle['air'] != null) {
        _ambientAirSample = bundle['air'];
      }
    });
    return _assetLoadFuture!;
  }

  /// Registers a decoded PCM sample manually (for custom assets or tests).
  void registerInstrumentSample(
    NeomInstrumentType type,
    NeomAudioSample sample,
  ) {
    if (type == NeomInstrumentType.none) return;
    _instrumentSamples[type] = sample;
  }

  /// Registers a decoded atmospheric loop sample manually.
  void registerAmbientAirSample(NeomAudioSample sample) {
    _ambientAirSample = sample;
  }

  // ─── Real-Time Synthesis State (pre-allocated, zero GC in hot loop) ───
  double _droneSubPhase = 0.0;
  double _droneFifthPhase = 0.0;
  double _droneOctavePhase = 0.0;
  double _droneDetunePhase = 0.0;
  double _droneShimmerLfo = 0.0;

  // Organic pulse layer state (heartbeat / shamanic drum / breath wave)
  double _pulseTime = 0.0;
  double _pulseOsc1 = 0.0;
  double _pulseOsc2 = 0.0;
  int _pulseBeatIndex = 0;
  double _pulseBreathLpL = 0.0;
  double _pulseBreathLpR = 0.0;

  // Spatial sparkle / nature accent state (cave drops / starlight / night forest / hearth)
  double _sparkleTimer = 1.2;
  double _sparkleEnv = 0.0;
  double _sparklePhase1 = 0.0;
  double _sparklePhase2 = 0.0;
  double _sparkleHz = 880.0;
  double _sparklePan = 0.0;
  double _sparkleAge = 0.0;
  double _cricketPhaseA = 0.0;
  double _cricketPhaseB = 0.0;
  double _cricketModA = 0.0;
  double _cricketModB = 0.0;
  double _fireRumbleL = 0.0;
  double _fireRumbleR = 0.0;
  double _crackleEnv = 0.0;
  double _cracklePan = 0.0;

  // Omming choir oscillators & formant filters
  double _omCyclePhase = 0.0; // 0..1 across full breath cycle
  double _omPhaseL = 0.0;
  double _omPhaseC = 0.0;
  double _omPhaseR = 0.0;
  double _omFifthPhase = 0.0;
  double _omVibPhase = 0.0;
  int _formantUpdateCounter = 0;

  final _BiquadBandpass _f1L = _BiquadBandpass();
  final _BiquadBandpass _f2L = _BiquadBandpass();
  final _BiquadBandpass _f3L = _BiquadBandpass();
  final _BiquadBandpass _f1R = _BiquadBandpass();
  final _BiquadBandpass _f2R = _BiquadBandpass();
  final _BiquadBandpass _f3R = _BiquadBandpass();

  // Atmospheric noise / loop state
  int _rngState = 0x5EED108;
  double _pinkB0 = 0.0, _pinkB1 = 0.0, _pinkB2 = 0.0;
  double _pinkB3 = 0.0, _pinkB4 = 0.0, _pinkB5 = 0.0, _pinkB6 = 0.0;
  double _brownL = 0.0, _brownR = 0.0;
  double _airLfoPhase = 0.0;
  double _airSamplePosL = 0.0;
  double _airSamplePosR = 0.0;
  final _BiquadBandpass _airFilterL = _BiquadBandpass();
  final _BiquadBandpass _airFilterR = _BiquadBandpass();
  double _dropPhase = 0.0;
  double _dropEnv = 0.0;
  double _dropHz = 1200.0;
  double _dropPan = 0.0;

  // Polyphonic instrument scheduler (4 simultaneous stereo voices)
  final List<_InstrumentVoice> _voices =
      List.generate(4, (_) => _InstrumentVoice());
  int _nextVoiceSlot = 0;
  double _secondsUntilNextInstrument = 2.2;
  int _melodyStepIndex = 0;
  bool _manualTriggerPending = false;
  NeomInstrumentType? _manualTriggerType;

  // Just-intonation pentatonic scale ratios for lyrical Bansuri flute phrases
  static const List<double> _pentatonicRatios = [
    1.0,
    9.0 / 8.0,
    5.0 / 4.0,
    3.0 / 2.0,
    5.0 / 3.0,
    2.0,
    3.0 / 2.0,
    5.0 / 4.0,
  ];

  // Lightweight stereo cross-feedback temple space delay (prime lengths)
  static const int _delayLenL = 8511; // ~193 ms at 44.1 kHz
  static const int _delayLenR = 11951; // ~271 ms at 44.1 kHz
  final Float32List _delayBufL = Float32List(_delayLenL);
  final Float32List _delayBufR = Float32List(_delayLenR);
  int _delayIdxL = 0;
  int _delayIdxR = 0;
  double _delayLpL = 0.0;
  double _delayLpR = 0.0;

  // Visual telemetry (read safely from UI animation frames at 60 FPS)
  double _currentOmmingLevel = 0.0;
  double _currentInstrumentPulse = 0.0;
  double _currentAirLevel = 0.0;
  double _currentLoopLevel = 0.0;

  NeomSoundscapeSnapshot get snapshot => NeomSoundscapeSnapshot(
    enabled: enabled,
    ommingLevel: _currentOmmingLevel,
    ommingCyclePhase: _omCyclePhase,
    instrumentPulse: _currentInstrumentPulse,
    airLevel: _currentAirLevel,
    loopLevel: _currentLoopLevel,
    activeLoopCount: _loopTracks.where((t) => !t.muted).length,
    droneMix: droneMix,
    ommingMix: ommingMix,
    airMix: airMix,
    instrumentMix: instrumentMix,
    loopMix: loopMix,
    mantra: mantra,
    atmosphere: atmosphere,
    instrument: instrument,
  );

  /// Requests an immediate Gong / Singing Bowl / Flute / Chimes strike on the
  /// next audio sample, synced harmoniously to the active frequency.
  void triggerInstrument([NeomInstrumentType? overrideType]) {
    _manualTriggerType = overrideType;
    _manualTriggerPending = true;
  }

  /// Folds any frequency (40..2500 Hz) by clean octaves into the warm human
  /// chest-chant register [92.0, 184.0] Hz so Omming stays deeply resonant
  /// regardless of the chosen carrier frequency.
  static double foldToVocalRegister(double hz) {
    if (!hz.isFinite || hz <= 0) return 136.1;
    var f = hz;
    while (f > 184.0) {
      f *= 0.5;
    }
    while (f < 92.0) {
      f *= 2.0;
    }
    return f;
  }

  /// Folds a frequency into a comfortable melodic instrument register.
  static double foldToRegister(double hz, double minHz, double maxHz) {
    if (!hz.isFinite || hz <= 0) return minHz;
    var f = hz;
    while (f > maxHz) {
      f *= 0.5;
    }
    while (f < minHz) {
      f *= 2.0;
    }
    return f;
  }

  /// Resets oscillators, filters, voices, and delay tails cleanly.
  void reset() {
    _droneSubPhase = 0.0;
    _droneFifthPhase = 0.0;
    _droneOctavePhase = 0.0;
    _droneDetunePhase = 0.0;
    _droneShimmerLfo = 0.0;
    _pulseTime = 0.0;
    _pulseOsc1 = 0.0;
    _pulseOsc2 = 0.0;
    _pulseBeatIndex = 0;
    _pulseBreathLpL = 0.0;
    _pulseBreathLpR = 0.0;
    _sparkleTimer = 1.2;
    _sparkleEnv = 0.0;
    _sparklePhase1 = 0.0;
    _sparklePhase2 = 0.0;
    _sparkleAge = 0.0;
    _cricketPhaseA = 0.0;
    _cricketPhaseB = 0.0;
    _cricketModA = 0.0;
    _cricketModB = 0.0;
    _fireRumbleL = 0.0;
    _fireRumbleR = 0.0;
    _crackleEnv = 0.0;
    _omCyclePhase = 0.0;
    _omPhaseL = 0.0;
    _omPhaseC = 0.0;
    _omPhaseR = 0.0;
    _omFifthPhase = 0.0;
    _omVibPhase = 0.0;
    _formantUpdateCounter = 0;
    _f1L.reset();
    _f2L.reset();
    _f3L.reset();
    _f1R.reset();
    _f2R.reset();
    _f3R.reset();
    _pinkB0 = _pinkB1 = _pinkB2 = _pinkB3 = _pinkB4 = _pinkB5 = _pinkB6 = 0.0;
    _brownL = _brownR = 0.0;
    _airLfoPhase = 0.0;
    _airSamplePosL = 0.0;
    _airSamplePosR = 0.0;
    _airFilterL.reset();
    _airFilterR.reset();
    _dropEnv = 0.0;
    for (final v in _voices) {
      v.reset();
    }
    _secondsUntilNextInstrument = 2.0;
    _melodyStepIndex = 0;
    _manualTriggerPending = false;
    _manualTriggerType = null;
    _delayBufL.fillRange(0, _delayLenL, 0.0);
    _delayBufR.fillRange(0, _delayLenR, 0.0);
    _delayIdxL = 0;
    _delayIdxR = 0;
    _delayLpL = 0.0;
    _delayLpR = 0.0;
    _currentOmmingLevel = 0.0;
    _currentInstrumentPulse = 0.0;
    _currentAirLevel = 0.0;
    _currentLoopLevel = 0.0;
    for (final t in _loopTracks) {
      t.resetPosition();
    }
  }

  /// Fast deterministic Xorshift32 noise in [-1.0, 1.0].
  double _nextWhiteNoise() {
    var x = _rngState;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= (x >> 17) & 0xFFFFFFFF;
    x ^= (x << 5) & 0xFFFFFFFF;
    _rngState = x == 0 ? 0x5EED108 : x;
    return ((_rngState & 0xFFFF) / 32768.0) - 1.0;
  }

  double _nextPinkNoise() {
    final w = _nextWhiteNoise();
    _pinkB0 = 0.99886 * _pinkB0 + w * 0.0555179;
    _pinkB1 = 0.99332 * _pinkB1 + w * 0.0750759;
    _pinkB2 = 0.96900 * _pinkB2 + w * 0.1538520;
    _pinkB3 = 0.86650 * _pinkB3 + w * 0.3104856;
    _pinkB4 = 0.55000 * _pinkB4 + w * 0.5329522;
    _pinkB5 = -0.7616 * _pinkB5 - w * 0.0168980;
    final pink =
        (_pinkB0 + _pinkB1 + _pinkB2 + _pinkB3 + _pinkB4 + _pinkB5 + _pinkB6 +
            w * 0.5362) *
        0.11;
    _pinkB6 = w * 0.115926;
    return pink;
  }

  /// Renders one stereo soundscape sample (normalized roughly in [-1, 1])
  /// harmonized to [carrierHz] at [sampleRate].
  (double, double) renderSample({
    required double carrierHz,
    required double sampleRate,
  }) {
    if (!enabled) return (0.0, 0.0);

    const twoPi = 2.0 * pi;
    final dt = 1.0 / sampleRate;
    final safeCarrier =
        carrierHz.isFinite ? carrierHz.clamp(40.0, 2000.0) : 136.1;

    // ═══════════════════════════════════════════════════════════
    // 1. WARM HARMONIC DRONE / SELECTABLE HARMONIC PAD
    // ═══════════════════════════════════════════════════════════
    double padL = 0.0;
    double padR = 0.0;
    final safeDroneMix = droneMix.clamp(0.0, 1.0);
    final safeWarmth = droneWarmth.clamp(0.0, 1.0);
    final safeHarmMix = harmonicMix.clamp(0.0, 1.0);
    final useCustomHarmonic =
        harmonicPad != NeomHarmonicPadType.none && safeHarmMix > 0.001;
    if (useCustomHarmonic || (safeDroneMix > 0.001 && safeWarmth > 0.001)) {
      final subHz = foldToRegister(safeCarrier * 0.5, 52.0, 140.0);
      final fifthHz = foldToRegister(safeCarrier * 1.5, 160.0, 480.0);
      final octHz = foldToRegister(safeCarrier, 110.0, 440.0);
      _droneSubPhase += twoPi * subHz * dt;
      _droneFifthPhase += twoPi * fifthHz * dt;
      _droneOctavePhase += twoPi * octHz * dt;
      _droneDetunePhase += twoPi * (octHz + 0.42) * dt;
      _droneShimmerLfo += twoPi * 0.11 * dt;
      if (_droneSubPhase >= twoPi) _droneSubPhase -= twoPi;
      if (_droneFifthPhase >= twoPi) _droneFifthPhase -= twoPi;
      if (_droneOctavePhase >= twoPi) _droneOctavePhase -= twoPi;
      if (_droneDetunePhase >= twoPi) _droneDetunePhase -= twoPi;
      if (_droneShimmerLfo >= twoPi) _droneShimmerLfo -= twoPi;

      final shimmerL = 0.5 + 0.5 * sin(_droneShimmerLfo);
      final shimmerR = 0.5 + 0.5 * cos(_droneShimmerLfo);

      if (safeDroneMix > 0.001 && safeWarmth > 0.001) {
        final subWave = sin(_droneSubPhase) * 0.42;
        final fifthWave = sin(_droneFifthPhase) * 0.16;
        final padGain = safeDroneMix * safeWarmth * 0.55;
        padL += (subWave + fifthWave * (0.65 + 0.35 * shimmerL)) * padGain;
        padR += (subWave + fifthWave * (0.65 + 0.35 * shimmerR)) * padGain;
      }

      if (useCustomHarmonic) {
        double hL = 0.0;
        double hR = 0.0;
        switch (harmonicPad) {
          case NeomHarmonicPadType.tanpura:
            final sub = sin(_droneSubPhase) * 0.44;
            final fifth =
                (sin(_droneFifthPhase) + 0.25 * sin(2.0 * _droneFifthPhase)) *
                0.24;
            final root = sin(_droneOctavePhase) * 0.16;
            hL = sub + root * 0.8 + fifth * (0.6 + 0.4 * shimmerL);
            hR = sub + root * 0.8 + fifth * (0.6 + 0.4 * shimmerR);
            break;
          case NeomHarmonicPadType.subOctave:
            final swell = 0.72 + 0.28 * shimmerL;
            final deep =
                sin(_droneSubPhase) * 0.58 + sin(_droneOctavePhase) * 0.16;
            hL = deep * swell;
            hR = deep * (0.72 + 0.28 * shimmerR);
            break;
          case NeomHarmonicPadType.etherealChoir:
            final choirL =
                sin(_droneOctavePhase) * 0.32 +
                sin(_droneFifthPhase) * 0.28 * (0.65 + 0.35 * shimmerL) +
                sin(2.0 * _droneOctavePhase) * 0.14;
            final choirR =
                sin(_droneDetunePhase) * 0.32 +
                sin(_droneFifthPhase) * 0.28 * (0.65 + 0.35 * shimmerR) +
                sin(2.0 * _droneDetunePhase) * 0.14;
            hL = choirL;
            hR = choirR;
            break;
          case NeomHarmonicPadType.crystalFifth:
            final hi1 = sin(2.0 * _droneOctavePhase) * 0.26;
            final hi2 = sin(2.0 * _droneFifthPhase) * 0.20;
            hL = hi1 * (0.55 + 0.45 * shimmerL) + hi2 * (0.55 + 0.45 * shimmerR);
            hR = hi1 * (0.55 + 0.45 * shimmerR) + hi2 * (0.55 + 0.45 * shimmerL);
            break;
          case NeomHarmonicPadType.none:
            break;
        }
        padL += hL * safeHarmMix * 0.46;
        padR += hR * safeHarmMix * 0.46;
      }
    }

    // ═══════════════════════════════════════════════════════════
    // 2. REAL-TIME VOCAL "OMMING" / SEED MANTRA FORMANT CHOIR
    // ═══════════════════════════════════════════════════════════
    double omL = 0.0;
    double omR = 0.0;
    final safeOmMix = ommingMix.clamp(0.0, 1.0);
    if (mantra != NeomMantraVoice.none && safeOmMix > 0.001) {
      final cycleSec = ommingCycleSeconds.clamp(5.0, 22.0);
      _omCyclePhase += dt / cycleSec;
      if (_omCyclePhase >= 1.0) _omCyclePhase -= 1.0;

      // Breath-shaped Omming amplitude envelope:
      // 0.00..0.14 inhale fade-in | 0.14..0.68 vocal sustain | 0.68..0.80 fade-out
      // 0.80..1.00 natural quiet breath pause while drone & air remain steady.
      double env = 0.0;
      if (_omCyclePhase < 0.14) {
        final u = _omCyclePhase / 0.14;
        env = 0.5 - 0.5 * cos(u * pi);
      } else if (_omCyclePhase < 0.68) {
        env = 1.0 - 0.08 * ((_omCyclePhase - 0.14) / 0.54);
      } else if (_omCyclePhase < 0.80) {
        final u = (_omCyclePhase - 0.68) / 0.12;
        env = 0.92 * (0.5 + 0.5 * cos(u * pi));
      } else {
        env = 0.0;
      }
      _currentOmmingLevel = env * safeOmMix;

      if (env > 0.0005) {
        // Update vocal formant resonators smoothly every 32 samples (~0.7 ms)
        if (_formantUpdateCounter <= 0) {
          _formantUpdateCounter = 32;
          final (o1, o2, o3) = mantra.openFormants;
          final (m1, m2, m3) = mantra.midFormants;
          final (n1, n2, n3) = mantra.nasalFormants;

          // Smooth vowel glide: open (0.0..0.28) -> mid OO (0.28..0.52) -> nasal MM (0.52..0.80)
          double f1, f2, f3;
          if (_omCyclePhase < 0.30) {
            final t = (_omCyclePhase / 0.30).clamp(0.0, 1.0);
            f1 = o1 + (m1 - o1) * t;
            f2 = o2 + (m2 - o2) * t;
            f3 = o3 + (m3 - o3) * t;
          } else {
            final t = ((_omCyclePhase - 0.30) / 0.42).clamp(0.0, 1.0);
            final smoothT = t * t * (3.0 - 2.0 * t);
            f1 = m1 + (n1 - m1) * smoothT;
            f2 = m2 + (n2 - m2) * smoothT;
            f3 = m3 + (n3 - m3) * smoothT;
          }

          _f1L.configure(f1 * 0.992, 5.2, sampleRate);
          _f2L.configure(f2 * 0.990, 7.5, sampleRate);
          _f3L.configure(f3, 9.5, sampleRate);
          _f1R.configure(f1 * 1.008, 5.2, sampleRate);
          _f2R.configure(f2 * 1.010, 7.5, sampleRate);
          _f3R.configure(f3 * 1.005, 9.5, sampleRate);
        }
        _formantUpdateCounter--;

        final vocalHz = foldToVocalRegister(safeCarrier);
        _omVibPhase += twoPi * 4.65 * dt;
        if (_omVibPhase >= twoPi) _omVibPhase -= twoPi;
        final vib = 1.0 + 0.0036 * sin(_omVibPhase);

        _omPhaseL += twoPi * ((vocalHz - 0.36) * vib) * dt;
        _omPhaseC += twoPi * (vocalHz * vib) * dt;
        _omPhaseR += twoPi * ((vocalHz + 0.36) * vib) * dt;
        _omFifthPhase += twoPi * (vocalHz * 1.5 * vib) * dt;
        if (_omPhaseL >= twoPi) _omPhaseL -= twoPi;
        if (_omPhaseC >= twoPi) _omPhaseC -= twoPi;
        if (_omPhaseR >= twoPi) _omPhaseR -= twoPi;
        if (_omFifthPhase >= twoPi) _omFifthPhase -= twoPi;

        // Warm bandlimited glottal choir excitation (6 harmonics, natural rolloff)
        double glottal(double p) =>
            sin(p) +
            0.58 * sin(2.0 * p) +
            0.38 * sin(3.0 * p) +
            0.24 * sin(4.0 * p) +
            0.14 * sin(5.0 * p) +
            0.08 * sin(6.0 * p);

        final voiceC = glottal(_omPhaseC);
        final fifthHalo =
            (sin(_omFifthPhase) + 0.35 * sin(2.0 * _omFifthPhase)) * 0.22;
        final excL = (glottal(_omPhaseL) * 0.55 + voiceC * 0.45 + fifthHalo) * 0.42;
        final excR = (glottal(_omPhaseR) * 0.55 + voiceC * 0.45 + fifthHalo) * 0.42;

        // Formant parallel bank + subtle direct chest fundamental
        final formL =
            _f1L.process(excL) * 0.65 +
            _f2L.process(excL) * 0.36 +
            _f3L.process(excL) * 0.14 +
            sin(_omPhaseC) * 0.24;
        final formR =
            _f1R.process(excR) * 0.65 +
            _f2R.process(excR) * 0.36 +
            _f3R.process(excR) * 0.14 +
            sin(_omPhaseC) * 0.24;

        final omGain = env * safeOmMix * 0.68;
        omL = formL * omGain;
        omR = formR * omGain;
      }
    } else {
      _currentOmmingLevel = 0.0;
    }

    // ═══════════════════════════════════════════════════════════
    // 3. CONTINUOUS ATMOSPHERE BED (Hybrid WAV loop + stereo DSP)
    // ═══════════════════════════════════════════════════════════
    double airL = 0.0;
    double airR = 0.0;
    final safeAirMix = airMix.clamp(0.0, 1.0);
    if (atmosphere != NeomAtmosphereType.none && safeAirMix > 0.001) {
      _airLfoPhase += twoPi * 0.085 * dt;
      if (_airLfoPhase >= twoPi) _airLfoPhase -= twoPi;
      final swellL = 0.65 + 0.35 * sin(_airLfoPhase);
      final swellR = 0.65 + 0.35 * cos(_airLfoPhase * 0.93);

      switch (atmosphere) {
        case NeomAtmosphereType.cosmicWind:
          final airAsset = _ambientAirSample;
          if (airAsset != null && airAsset.length > 2) {
            // Stereo offset read-heads into seamless bundled WAV loop!
            final step = airAsset.sampleRate / sampleRate;
            if (_airSamplePosR == 0.0 && _airSamplePosL == 0.0) {
              _airSamplePosR = airAsset.length * 0.37;
            }
            final iL = _airSamplePosL.floor() % airAsset.length;
            final iL2 = (iL + 1) % airAsset.length;
            final fL = _airSamplePosL - _airSamplePosL.floor();
            final sL = airAsset.samples[iL] * (1.0 - fL) +
                airAsset.samples[iL2] * fL;

            final iR = _airSamplePosR.floor() % airAsset.length;
            final iR2 = (iR + 1) % airAsset.length;
            final fR = _airSamplePosR - _airSamplePosR.floor();
            final sR = airAsset.samples[iR] * (1.0 - fR) +
                airAsset.samples[iR2] * fR;

            _airSamplePosL = (_airSamplePosL + step) % airAsset.length;
            _airSamplePosR = (_airSamplePosR + step) % airAsset.length;

            // Blend bundled WAV air with subtle live stereo shimmer
            final pink = _nextPinkNoise();
            airL = (sL * 0.78 * swellL + pink * 0.16) * safeAirMix * 0.58;
            airR = (sR * 0.78 * swellR + pink * 0.16) * safeAirMix * 0.58;
          } else {
            // Pure DSP fallback for cosmic wind
            if ((_formantUpdateCounter & 31) == 0) {
              _airFilterL.configure(380.0 + 240.0 * swellL, 1.4, sampleRate);
              _airFilterR.configure(420.0 + 240.0 * swellR, 1.4, sampleRate);
            }
            final p1 = _nextPinkNoise();
            final p2 = _nextPinkNoise();
            airL = _airFilterL.process(p1) * safeAirMix * 0.55;
            airR = _airFilterR.process(p2) * safeAirMix * 0.55;
          }
          break;

        case NeomAtmosphereType.softRain:
          final wL = _nextPinkNoise();
          final wR = _nextPinkNoise();
          // Occasional gentle raindrop micro-pings
          if (_dropEnv < 0.002 && (_rngState & 0x1FFF) == 7) {
            _dropEnv = 0.25 + ((_rngState >> 16) & 0xFF) / 512.0;
            _dropHz = 950.0 + ((_rngState >> 8) & 0xFF) * 7.0;
            _dropPan = (((_rngState >> 4) & 0xFF) / 127.5) - 1.0;
            _dropPhase = 0.0;
          }
          double dropL = 0.0;
          double dropR = 0.0;
          if (_dropEnv > 0.001) {
            _dropPhase += twoPi * _dropHz * dt;
            final d = sin(_dropPhase) * _dropEnv;
            _dropEnv *= 0.9965;
            dropL = d * (0.5 - 0.4 * _dropPan);
            dropR = d * (0.5 + 0.4 * _dropPan);
          }
          airL = (wL * 0.48 + dropL * 0.18) * safeAirMix * 0.62;
          airR = (wR * 0.48 + dropR * 0.18) * safeAirMix * 0.62;
          break;

        case NeomAtmosphereType.oceanBreath:
          final tide = 0.5 - 0.5 * cos(_airLfoPhase * 1.25);
          final surf = tide * tide;
          final wL = _nextPinkNoise();
          final wR = _nextPinkNoise();
          _brownL = (_brownL + wL * 0.04).clamp(-1.0, 1.0) * 0.992;
          _brownR = (_brownR + wR * 0.04).clamp(-1.0, 1.0) * 0.992;
          airL = (_brownL * 0.9 + wL * 0.28 * surf) * (0.35 + 0.65 * surf) *
              safeAirMix * 0.72;
          airR = (_brownR * 0.9 + wR * 0.28 * surf) * (0.35 + 0.65 * surf) *
              safeAirMix * 0.72;
          break;

        case NeomAtmosphereType.deepEther:
          final wL = _nextWhiteNoise();
          final wR = _nextWhiteNoise();
          _brownL = (_brownL + wL * 0.028).clamp(-1.0, 1.0) * 0.996;
          _brownR = (_brownR + wR * 0.028).clamp(-1.0, 1.0) * 0.996;
          airL = _brownL * (0.7 + 0.3 * swellL) * safeAirMix * 0.80;
          airR = _brownR * (0.7 + 0.3 * swellR) * safeAirMix * 0.80;
          break;

        case NeomAtmosphereType.none:
          break;
      }
      _currentAirLevel = safeAirMix * (0.5 + 0.5 * swellL);
    } else {
      _currentAirLevel = 0.0;
    }

    // ═══════════════════════════════════════════════════════════
    // 4. PERIODIC & ON-DEMAND INSTRUMENTS (Gong / Bowl / Flute / Chimes)
    // ═══════════════════════════════════════════════════════════
    double instL = 0.0;
    double instR = 0.0;
    final safeInstMix = instrumentMix.clamp(0.0, 1.0);

    // Handle manual on-demand trigger (e.g., user taps Gong / Flute icon)
    if (_manualTriggerPending) {
      _manualTriggerPending = false;
      final trigType = _manualTriggerType ?? instrument;
      _manualTriggerType = null;
      if (trigType != NeomInstrumentType.none) {
        _spawnInstrumentVoice(trigType, safeCarrier, sampleRate);
      }
    }

    // Automatic meditative interval scheduler
    if (instrument != NeomInstrumentType.none && safeInstMix > 0.001) {
      _secondsUntilNextInstrument -= dt;
      if (_secondsUntilNextInstrument <= 0.0) {
        _spawnInstrumentVoice(instrument, safeCarrier, sampleRate);
        final baseInterval = instrumentIntervalSeconds.clamp(4.0, 45.0);
        // Organic ±12% timing drift so strikes feel alive, not metronomic
        final jitter = 0.88 + ((_rngState & 0xFF) / 255.0) * 0.24;
        _secondsUntilNextInstrument = baseInterval * jitter;
      }
    }

    // Sum active polyphonic voices
    for (int v = 0; v < _voices.length; v++) {
      final voice = _voices[v];
      if (!voice.active) continue;
      final s = voice.nextMono(sampleRate);
      instL += s * voice.panL;
      instR += s * voice.panR;
    }
    instL *= safeInstMix * 0.78;
    instR *= safeInstMix * 0.78;

    // Smooth visual pulse decay (flashes on strike, fades over ~2.2s)
    _currentInstrumentPulse *= 0.99993;

    // ═══════════════════════════════════════════════════════════
    // 5. USER VOICE / SOUND LOOPER TRACKS (Seamless Stereo Layers)
    // ═══════════════════════════════════════════════════════════
    double loopL = 0.0;
    double loopR = 0.0;
    double loopWetL = 0.0;
    double loopWetR = 0.0;
    final safeLoopMix = loopMix.clamp(0.0, 1.0);
    if (_loopTracks.isNotEmpty && safeLoopMix > 0.001) {
      for (int t = 0; t < _loopTracks.length; t++) {
        final track = _loopTracks[t];
        if (track.muted) continue;
        final s = track.nextMono(sampleRate);
        if (s == 0.0) continue;
        final panAngle = ((track.pan.clamp(-1.0, 1.0) + 1.0) * 0.25) * pi;
        final sL = s * cos(panAngle);
        final sR = s * sin(panAngle);
        loopL += sL;
        loopR += sR;
        if (track.reverbSend) {
          loopWetL += sL;
          loopWetR += sR;
        }
      }
      loopL *= safeLoopMix * 0.85;
      loopR *= safeLoopMix * 0.85;
      loopWetL *= safeLoopMix * 0.42;
      loopWetR *= safeLoopMix * 0.42;
      final absLoop = (loopL.abs() + loopR.abs()) * 0.5;
      _currentLoopLevel = _currentLoopLevel * 0.996 + absLoop * 0.004;
    } else {
      _currentLoopLevel *= 0.995;
    }

    // ═══════════════════════════════════════════════════════════
    // 5B. ORGANIC SOMATIC PULSE (Heartbeat / Shamanic Drum / Breath Wave)
    // ═══════════════════════════════════════════════════════════
    double pulseL = 0.0;
    double pulseR = 0.0;
    double pulseWetL = 0.0;
    double pulseWetR = 0.0;
    final safePulseMix = pulseMix.clamp(0.0, 1.0);
    if (organicPulse != NeomOrganicPulseType.none && safePulseMix > 0.001) {
      _pulseTime += dt;
      switch (organicPulse) {
        case NeomOrganicPulseType.heartbeat:
          if (_pulseTime >= 1.0) {
            _pulseTime -= 1.0;
            _pulseOsc1 = 0.0;
            _pulseOsc2 = 0.0;
          }
          double hb = 0.0;
          if (_pulseTime < 0.17) {
            final t = _pulseTime;
            final f = 74.0 - 26.0 * (t / 0.17);
            _pulseOsc1 += twoPi * f * dt;
            final att = (t / 0.014).clamp(0.0, 1.0);
            hb = sin(_pulseOsc1) * att * exp(-t * 20.0) * 0.92;
          } else if (_pulseTime >= 0.27 && _pulseTime < 0.43) {
            final t = _pulseTime - 0.27;
            final f = 86.0 - 28.0 * (t / 0.16);
            _pulseOsc2 += twoPi * f * dt;
            final att = (t / 0.012).clamp(0.0, 1.0);
            hb = sin(_pulseOsc2) * att * exp(-t * 24.0) * 0.66;
          }
          pulseL = hb * safePulseMix * 0.58;
          pulseR = hb * safePulseMix * 0.58;
          break;

        case NeomOrganicPulseType.shamanicDrum:
          const cycle = 0.42; // ~2.38 Hz grounded meditative cadence
          if (_pulseTime >= cycle) {
            _pulseTime -= cycle;
            _pulseBeatIndex = (_pulseBeatIndex + 1) & 3;
            _pulseOsc1 = 0.0;
            _pulseOsc2 = 0.0;
          }
          final t = _pulseTime;
          final accent = _pulseBeatIndex == 0 ? 1.0 : 0.72;
          final drumBase = foldToRegister(safeCarrier * 0.5, 58.0, 86.0);
          final pitch = drumBase * (1.0 + 0.65 * exp(-t * 36.0));
          _pulseOsc1 += twoPi * pitch * dt;
          _pulseOsc2 += twoPi * (pitch * 1.58) * dt;
          final att = (t / 0.008).clamp(0.0, 1.0);
          final body =
              (sin(_pulseOsc1) * 0.85 + sin(_pulseOsc2) * 0.24) *
              att *
              exp(-t * 8.2) *
              accent;
          final pan = _pulseBeatIndex.isEven ? -0.16 : 0.16;
          final g = body * safePulseMix * 0.54;
          pulseL = g * (0.5 - pan * 0.5);
          pulseR = g * (0.5 + pan * 0.5);
          pulseWetL = pulseL * 0.42;
          pulseWetR = pulseR * 0.42;
          break;

        case NeomOrganicPulseType.breathWave:
          const breathCycle = 10.9; // 5.5 BPM slow coherent breathing
          if (_pulseTime >= breathCycle) _pulseTime -= breathCycle;
          final phase = _pulseTime / breathCycle;
          // 0..0.42 inhale swell, 0.42..1.0 gentle exhale release
          final env = phase < 0.42
              ? sin((phase / 0.42) * pi * 0.5)
              : cos(((phase - 0.42) / 0.58) * pi * 0.5);
          final softEnv = env * env;
          final wL = _nextPinkNoise();
          final wR = _nextPinkNoise();
          _pulseBreathLpL = _pulseBreathLpL * 0.94 + wL * 0.06;
          _pulseBreathLpR = _pulseBreathLpR * 0.94 + wR * 0.06;
          pulseL = _pulseBreathLpL * softEnv * safePulseMix * 2.2;
          pulseR = _pulseBreathLpR * softEnv * safePulseMix * 2.2;
          break;

        case NeomOrganicPulseType.none:
          break;
      }
    }

    // ═══════════════════════════════════════════════════════════
    // 5C. SPATIAL NATURE & SPARKLE ACCENTS
    //     (Cave Drops / Starlight / Night Forest / Warm Hearth)
    // ═══════════════════════════════════════════════════════════
    double spkL = 0.0;
    double spkR = 0.0;
    double spkWetL = 0.0;
    double spkWetR = 0.0;
    final safeSparkleMix = sparkleMix.clamp(0.0, 1.0);
    if (sparkleLayer != NeomSparkleLayerType.none && safeSparkleMix > 0.001) {
      switch (sparkleLayer) {
        case NeomSparkleLayerType.caveDrops:
          _sparkleTimer -= dt;
          if (_sparkleTimer <= 0.0) {
            final r = _nextWhiteNoise();
            _sparkleTimer = 1.6 + (r.abs() * 2.4);
            final ratio =
                _pentatonicRatios[(_rngState >> 4) % _pentatonicRatios.length];
            _sparkleHz = foldToRegister(safeCarrier * 2.0, 460.0, 920.0) * ratio;
            _sparklePan = (_nextWhiteNoise() * 0.78).clamp(-0.85, 0.85);
            _sparklePhase1 = 0.0;
            _sparkleAge = 0.0;
            _sparkleEnv = 0.75;
          }
          if (_sparkleEnv > 0.0008) {
            _sparkleAge += dt;
            // Characteristic upward resonant bubble/droplet pitch chirp
            final chirpHz = _sparkleHz * (1.0 + 0.24 * (1.0 - exp(-_sparkleAge * 28.0)));
            _sparklePhase1 += twoPi * chirpHz * dt;
            final att = (_sparkleAge / 0.005).clamp(0.0, 1.0);
            final s = sin(_sparklePhase1) * _sparkleEnv * att;
            _sparkleEnv *= 0.99935;
            final g = s * safeSparkleMix * 0.42;
            spkL = g * (0.5 - 0.45 * _sparklePan);
            spkR = g * (0.5 + 0.45 * _sparklePan);
            spkWetL = spkL * 0.85;
            spkWetR = spkR * 0.85;
          }
          break;

        case NeomSparkleLayerType.starlight:
          _sparkleTimer -= dt;
          if (_sparkleTimer <= 0.0) {
            final r = _nextWhiteNoise();
            _sparkleTimer = 2.0 + (r.abs() * 2.6);
            final ratio =
                _pentatonicRatios[(_rngState >> 6) % _pentatonicRatios.length];
            _sparkleHz =
                foldToRegister(safeCarrier * 4.0, 680.0, 1480.0) * ratio;
            _sparklePan = (_nextWhiteNoise() * 0.85).clamp(-0.9, 0.9);
            _sparklePhase1 = 0.0;
            _sparklePhase2 = 0.0;
            _sparkleAge = 0.0;
            _sparkleEnv = 0.65;
          }
          if (_sparkleEnv > 0.0005) {
            _sparkleAge += dt;
            _sparklePhase1 += twoPi * _sparkleHz * dt;
            _sparklePhase2 += twoPi * (_sparkleHz * 1.5) * dt;
            final att = (_sparkleAge / 0.035).clamp(0.0, 1.0);
            final shimmer = 0.78 + 0.22 * sin(twoPi * 6.5 * _sparkleAge);
            final s =
                (sin(_sparklePhase1) * 0.75 + sin(_sparklePhase2) * 0.25) *
                _sparkleEnv *
                att *
                shimmer;
            _sparkleEnv *= 0.99993;
            final g = s * safeSparkleMix * 0.34;
            spkL = g * (0.5 - 0.45 * _sparklePan);
            spkR = g * (0.5 + 0.45 * _sparklePan);
            spkWetL = spkL * 0.78;
            spkWetR = spkR * 0.78;
          }
          break;

        case NeomSparkleLayerType.nightForest:
          _cricketPhaseA += twoPi * 3850.0 * dt;
          _cricketPhaseB += twoPi * 4280.0 * dt;
          _cricketModA += twoPi * 1.18 * dt;
          _cricketModB += twoPi * 0.87 * dt;
          if (_cricketPhaseA >= twoPi) _cricketPhaseA -= twoPi;
          if (_cricketPhaseB >= twoPi) _cricketPhaseB -= twoPi;
          if (_cricketModA >= twoPi) _cricketModA -= twoPi;
          if (_cricketModB >= twoPi) _cricketModB -= twoPi;
          final gateA = max(0.0, sin(_cricketModA));
          final gateB = max(0.0, sin(_cricketModB));
          final trillA =
              pow(gateA, 4.0) * (0.5 + 0.5 * sin(_cricketModA * 18.0));
          final trillB =
              pow(gateB, 4.0) * (0.5 + 0.5 * sin(_cricketModB * 16.0));
          final cA = sin(_cricketPhaseA) * trillA * 0.085;
          final cB = sin(_cricketPhaseB) * trillB * 0.075;
          final nightAir = _nextPinkNoise() * 0.08;
          spkL = (cA * 0.8 + cB * 0.25 + nightAir) * safeSparkleMix * 0.72;
          spkR = (cA * 0.25 + cB * 0.8 + nightAir) * safeSparkleMix * 0.72;
          spkWetL = spkL * 0.25;
          spkWetR = spkR * 0.25;
          break;

        case NeomSparkleLayerType.warmFire:
          final nL = _nextWhiteNoise();
          final nR = _nextWhiteNoise();
          _fireRumbleL = (_fireRumbleL + nL * 0.032).clamp(-1.0, 1.0) * 0.991;
          _fireRumbleR = (_fireRumbleR + nR * 0.032).clamp(-1.0, 1.0) * 0.991;
          // Gentle sporadic hearth ember crackles
          if (_crackleEnv < 0.005 && (_rngState & 0x0FFF) == 13) {
            _crackleEnv = 0.22 + ((_rngState >> 12) & 0xFF) / 720.0;
            _cracklePan = (_nextWhiteNoise() * 0.7).clamp(-0.75, 0.75);
          }
          double crk = 0.0;
          if (_crackleEnv > 0.002) {
            crk = _nextWhiteNoise() * _crackleEnv;
            _crackleEnv *= 0.972;
          }
          spkL = (_fireRumbleL * 0.52 + crk * (0.5 - 0.4 * _cracklePan)) *
              safeSparkleMix *
              0.78;
          spkR = (_fireRumbleR * 0.52 + crk * (0.5 + 0.4 * _cracklePan)) *
              safeSparkleMix *
              0.78;
          break;

        case NeomSparkleLayerType.none:
          break;
      }
    }

    // ═══════════════════════════════════════════════════════════
    // 6. GENTLE STEREO TEMPLE SPACE DIFFUSION (Omming + Instruments + Loops)
    // ═══════════════════════════════════════════════════════════
    final wetSendL =
        omL * 0.42 + instL * 0.55 + loopWetL + pulseWetL + spkWetL;
    final wetSendR =
        omR * 0.42 + instR * 0.55 + loopWetR + pulseWetR + spkWetR;

    final delayedL = _delayBufL[_delayIdxL];
    final delayedR = _delayBufR[_delayIdxR];

    // Gentle low-pass damping inside reverb tail for warm organic decay
    _delayLpL = _delayLpL * 0.72 + delayedL * 0.28;
    _delayLpR = _delayLpR * 0.72 + delayedR * 0.28;

    _delayBufL[_delayIdxL] = (wetSendL + _delayLpR * 0.24).clamp(-1.5, 1.5);
    _delayBufR[_delayIdxR] = (wetSendR + _delayLpL * 0.24).clamp(-1.5, 1.5);
    _delayIdxL = (_delayIdxL + 1) % _delayLenL;
    _delayIdxR = (_delayIdxR + 1) % _delayLenR;

    final outL =
        padL + omL + airL + instL + loopL + pulseL + spkL + _delayLpL * 0.32;
    final outR =
        padR + omR + airR + instR + loopR + pulseR + spkR + _delayLpR * 0.32;
    return (outL, outR);
  }

  void _spawnInstrumentVoice(
    NeomInstrumentType type,
    double carrierHz,
    double outputSampleRate,
  ) {
    final slot = _voices[_nextVoiceSlot];
    _nextVoiceSlot = (_nextVoiceSlot + 1) % _voices.length;

    // Alternating gentle stereo placement for spatial richness
    final pan = (_melodyStepIndex.isEven ? -0.28 : 0.28);
    final ratio = _pentatonicRatios[_melodyStepIndex % _pentatonicRatios.length];
    _melodyStepIndex++;

    // Pulse telemetry for Mandala shockwave animation
    _currentInstrumentPulse = 1.0;

    final sample = _instrumentSamples[type];
    if (sample != null) {
      final srRatio = sample.sampleRate / outputSampleRate;
      double pitchMultiplier = 1.0;

      switch (type) {
        case NeomInstrumentType.tibetanGong:
          // Gentle tonal pull toward deep carrier octave while preserving bronze weight
          final targetHz = foldToRegister(carrierHz * 0.5, 55.0, 95.0);
          pitchMultiplier = (targetHz / sample.referenceHz).clamp(0.78, 1.28);
          break;
        case NeomInstrumentType.singingBowl:
          final targetHz = foldToRegister(
            carrierHz * (_melodyStepIndex.isEven ? 1.0 : 1.5),
            210.0,
            420.0,
          );
          pitchMultiplier = (targetHz / sample.referenceHz).clamp(0.72, 1.48);
          break;
        case NeomInstrumentType.etherealFlute:
          // Lyrical pentatonic Bansuri melody locked strictly to the session tonic!
          final tonicHz = foldToRegister(carrierHz, 220.0, 440.0);
          final noteHz = tonicHz * ratio;
          pitchMultiplier = (noteHz / sample.referenceHz).clamp(0.68, 1.85);
          break;
        case NeomInstrumentType.windChimes:
          final targetHz = foldToRegister(carrierHz, 220.0, 420.0);
          pitchMultiplier = (targetHz / sample.referenceHz).clamp(0.80, 1.38);
          break;
        case NeomInstrumentType.none:
          return;
      }

      slot.triggerSample(
        type: type,
        sample: sample,
        playbackRate: srRatio * pitchMultiplier,
        pan: pan,
      );
      return;
    }

    // Pure DSP physical modeling fallback
    final dspHz = switch (type) {
      NeomInstrumentType.tibetanGong =>
        foldToRegister(carrierHz * 0.5, 58.0, 110.0),
      NeomInstrumentType.singingBowl =>
        foldToRegister(carrierHz, 220.0, 440.0),
      NeomInstrumentType.etherealFlute =>
        foldToRegister(carrierHz, 220.0, 440.0) * ratio,
      NeomInstrumentType.windChimes =>
        foldToRegister(carrierHz, 220.0, 440.0),
      NeomInstrumentType.none => 220.0,
    };
    slot.triggerDsp(type: type, baseHz: dspHz, pan: pan);
  }

  /// Soft analog-style saturation (tanh approximation) preventing hard clipping
  /// when all 4 soundscape layers and binaural oscillators peak simultaneously.
  static double softClip(double x) {
    if (!x.isFinite) return 0.0;
    if (x <= -3.0) return -1.0;
    if (x >= 3.0) return 1.0;
    final x2 = x * x;
    return x * (27.0 + x2) / (27.0 + 9.0 * x2);
  }
}
