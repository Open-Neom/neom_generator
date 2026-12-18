import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';

import '../../engine/neom_soundscape_engine.dart';
import '../../ui/soundscape/neom_soundscape_visual_registry.dart';
import '../../utils/enums/neom_spatial_mode.dart';

/// Visual archetype rendered in real time behind the central glowing mandala.
enum NeomVortexStyle {
  /// Indigo/cosmic swirling energy vortex with 2-petal Ajna core + 16-point halo.
  ajnaOm,

  /// Traditional multi-petal lotus mandala over starry nebula filaments.
  lotusChakra,

  /// Deep cosmic iris & radial filaments (Third Eye / Pineal aesthetic).
  cosmicIris,

  /// Interlocking sacred star polygon (Sri/Shatkona inspired geometry).
  sacredStar,

  /// Slow nocturnal aurora rings for deep sleep & rest.
  auroraRing,
}

/// Discovery category for the hybrid audiovisual catalog.
enum NeomSoundscapeCategory {
  chakras,
  sleep,
  focus,
  sacred;

  String label(String lang) => switch (this) {
    NeomSoundscapeCategory.chakras =>
      lang == 'es' ? 'Chakras & Mantras' : 'Chakras & Mantras',
    NeomSoundscapeCategory.sleep =>
      lang == 'es' ? 'Sueño & Calma' : 'Sleep & Calm',
    NeomSoundscapeCategory.focus =>
      lang == 'es' ? 'Enfoque & Claridad' : 'Focus & Clarity',
    NeomSoundscapeCategory.sacred =>
      lang == 'es' ? 'Armonía & Templo' : 'Harmony & Temple',
  };
}

/// Custom-crafted real-time audiovisual soundscape preset.
///
/// Each preset configures all 4 layers of [NeomSoundscapeEngine] plus
/// the live 60 FPS Cosmic Mandala visual palette and sacred geometry.
class NeomSoundscapePreset {
  final String id;
  final Map<String, String> names;
  final Map<String, String> subtitles;
  final Map<String, String> descriptions;

  final NeomSoundscapeCategory category;
  final bool isPro;
  final int suggestedMinutes;

  // ─── Audio Layer Configuration ───
  final double carrierHz;
  final double binauralBeatHz;
  final double droneMix;
  final double droneWarmth;

  final NeomMantraVoice mantra;
  final double ommingMix;
  final double ommingCycleSeconds;

  final NeomAtmosphereType atmosphere;
  final double airMix;

  final NeomInstrumentType instrument;
  final double instrumentMix;
  final double instrumentIntervalSeconds;

  // ─── Live Cosmic Mandala & Spatial 3D Visual Configuration ───
  final int primaryColorValue;
  final int secondaryColorValue;
  final int glowColorValue;
  final int petalCount;
  final NeomVortexStyle visualStyle;
  final String centerGlyph;

  // ─── Suggested Cámara Neom Dynamics (Animated Panning, Breath & Ambient) ───
  final NeomSpatialMode suggestedSpatialMode;
  final double suggestedSpatialIntensity;
  final double suggestedOrbitSpeed;
  final double suggestedBreathRpm;
  final double suggestedBreathDepth;
  final bool suggestedBreathEnabled;
  final NeomAmbientVisualMode suggestedVisualMode;

  const NeomSoundscapePreset({
    required this.id,
    required this.names,
    required this.subtitles,
    required this.descriptions,
    required this.category,
    required this.carrierHz,
    required this.binauralBeatHz,
    this.droneMix = 0.72,
    this.droneWarmth = 0.48,
    this.mantra = NeomMantraVoice.om,
    this.ommingMix = 0.65,
    this.ommingCycleSeconds = 10.5,
    this.atmosphere = NeomAtmosphereType.cosmicWind,
    this.airMix = 0.35,
    this.instrument = NeomInstrumentType.tibetanGong,
    this.instrumentMix = 0.55,
    this.instrumentIntervalSeconds = 14.0,
    required this.primaryColorValue,
    required this.secondaryColorValue,
    required this.glowColorValue,
    this.petalCount = 12,
    this.visualStyle = NeomVortexStyle.lotusChakra,
    this.centerGlyph = 'ॐ',
    this.suggestedSpatialMode = NeomSpatialMode.orbit,
    this.suggestedSpatialIntensity = 0.42,
    this.suggestedOrbitSpeed = 0.12,
    this.suggestedBreathRpm = 5.5,
    this.suggestedBreathDepth = 0.42,
    this.suggestedBreathEnabled = false,
    this.suggestedVisualMode = NeomAmbientVisualMode.spatial3d,
    this.suggestedMinutes = 30,
    this.isPro = false,
  });

  double get rightFrequencyHz => carrierHz + binauralBeatHz;

  NeomNeuroState get targetState =>
      NeomNeuroState.fromBinauralBeatHz(binauralBeatHz);

  String getName(String locale) =>
      names[locale] ?? names['es'] ?? names['en'] ?? id;

  String getSubtitle(String locale) =>
      subtitles[locale] ?? subtitles['es'] ?? subtitles['en'] ?? '';

  String getDescription(String locale) =>
      descriptions[locale] ?? descriptions['es'] ?? descriptions['en'] ?? '';

  /// Applies this preset's layers directly to [engine].
  void applyTo(NeomSoundscapeEngine engine) {
    engine.enabled = true;
    engine.droneMix = droneMix;
    engine.droneWarmth = droneWarmth;
    engine.mantra = mantra;
    engine.ommingMix = ommingMix;
    engine.ommingCycleSeconds = ommingCycleSeconds;
    engine.atmosphere = atmosphere;
    engine.airMix = airMix;
    engine.instrument = instrument;
    engine.instrumentMix = instrumentMix;
    engine.instrumentIntervalSeconds = instrumentIntervalSeconds;
  }
}
