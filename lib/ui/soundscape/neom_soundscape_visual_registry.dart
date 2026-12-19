import 'package:flutter/material.dart';

import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../../utils/enums/neom_spatial_mode.dart';

/// Live ambient visual environment selectable directly inside the Sanctuary /
/// Cámara Viva player without interrupting audio synthesis.
enum NeomAmbientVisualMode {
  spatial3d,
  mandala,
  fractal,
  cymatics,
  flocking,
  neuromandala;

  String label(String locale) {
    final isEs = locale == 'es';
    return switch (this) {
      spatial3d => isEs ? 'Espacio 3D' : '3D Space',
      mandala => 'Mandala',
      fractal => isEs ? 'Fractales' : 'Fractals',
      cymatics => isEs ? 'Cimática' : 'Cymatics',
      flocking => 'NeuroFlocking',
      neuromandala => 'NeuroMandala',
    };
  }

  IconData get icon => switch (this) {
    spatial3d => Icons.view_in_ar_rounded,
    mandala => Icons.spa_rounded,
    fractal => Icons.blur_on_rounded,
    cymatics => Icons.grain_rounded,
    flocking => Icons.scatter_plot_rounded,
    neuromandala => Icons.flare_rounded,
  };
}

/// Frame-by-frame reactive acoustic + interactive state passed to injected
/// ambient visual layers (3D Space, GPU Fractals, Chladni Cymatics, NeuroMandala).
class NeomAmbientVisualState {
  final NeomAmbientVisualMode mode;
  final NeomSoundscapePreset preset;
  final double carrierHz;
  final double binauralBeatHz;
  final double timeSeconds;
  final bool isPlaying;
  final double ommingLevel;
  final double userVoiceRms;
  final bool isUserOmming;
  final double instrumentPulse;
  final double beatPhase;
  final double breathValue;
  final NeomSpatialMode spatialMode;
  final double spatialIntensity;
  final double orbitPhase;
  final NeomAtmosphereType atmosphere;
  final double airMix;
  final NeomInstrumentType instrument;
  final NeomMantraVoice mantra;
  final int loopTrackCount;
  final double loopLevel;
  final double userOrbitYaw;
  final double userOrbitPitch;

  const NeomAmbientVisualState({
    required this.mode,
    required this.preset,
    required this.carrierHz,
    required this.binauralBeatHz,
    required this.timeSeconds,
    required this.isPlaying,
    required this.ommingLevel,
    this.userVoiceRms = 0.0,
    this.isUserOmming = false,
    this.instrumentPulse = 0.0,
    this.beatPhase = 0.0,
    this.breathValue = 0.5,
    this.spatialMode = NeomSpatialMode.orbit,
    this.spatialIntensity = 0.45,
    this.orbitPhase = 0.0,
    this.atmosphere = NeomAtmosphereType.cosmicWind,
    this.airMix = 0.35,
    this.instrument = NeomInstrumentType.tibetanGong,
    this.mantra = NeomMantraVoice.om,
    this.loopTrackCount = 0,
    this.loopLevel = 0.0,
    this.userOrbitYaw = 0.0,
    this.userOrbitPitch = 0.0,
  });

  Color get primaryColor => Color(preset.primaryColorValue);
  Color get secondaryColor => Color(preset.secondaryColorValue);
  Color get glowColor => Color(preset.glowColorValue);
}

typedef NeomAmbientVisualBuilder = Widget? Function(
  BuildContext context,
  NeomAmbientVisualState state,
);

/// App-level visual layer injector so host apps (e.g. Cyberneom) can supply
/// real `flutter_scene` 3D chambers, GPU Fractals, Chladni Cymatics, and
/// NeuroMandala renderers into `neom_generator` without circular package deps.
class NeomSoundscapeVisualRegistry {
  NeomSoundscapeVisualRegistry._();

  static NeomAmbientVisualBuilder? ambientBuilder;
  static Set<NeomAmbientVisualMode> registeredModes = const {
    NeomAmbientVisualMode.mandala,
  };

  static bool supports(NeomAmbientVisualMode mode) {
    if (mode == NeomAmbientVisualMode.mandala) return true;
    return ambientBuilder != null && registeredModes.contains(mode);
  }

  static List<NeomAmbientVisualMode> get availableModes => [
    for (final m in NeomAmbientVisualMode.values)
      if (supports(m)) m,
  ];
}
