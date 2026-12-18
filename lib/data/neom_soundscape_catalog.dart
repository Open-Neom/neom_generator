import '../domain/models/neom_soundscape_preset.dart';
import '../engine/neom_soundscape_engine.dart';
import '../ui/soundscape/neom_soundscape_visual_registry.dart';
import '../utils/enums/neom_spatial_mode.dart';

/// Curated catalog of real-time hybrid audiovisual meditation sessions
/// combining continuous binaural drones, live vocal-formant Omming chants,
/// atmospheric air/rain/ocean beds, and pitch-locked Gong / Bowl / Flute assets.
///
/// Framed transparently as contemplative & acoustic experiences (no medical claims).
class NeomSoundscapeCatalog {
  NeomSoundscapeCatalog._();

  // ═══════════════════════════════════════════════════════════
  //  CHAKRAS & SEED MANTRAS (CONTEMPLATIVE TRADITION)
  // ═══════════════════════════════════════════════════════════

  static const thirdEyeOm = NeomSoundscapePreset(
    id: 'soundscape-third-eye-om',
    names: {
      'es': 'Tercer Ojo · Ajna (OM)',
      'en': 'Third Eye · Ajna (OM)',
      'fr': 'Troisième Œil · Ajna (OM)',
      'de': 'Drittes Auge · Ajna (OM)',
    },
    subtitles: {
      'es': 'Mantra OM · 221.2 Hz + Theta 4 Hz · Gong y Viento Cósmico',
      'en': 'OM Chant · 221.2 Hz + 4 Hz Theta · Gong & Cosmic Wind',
    },
    descriptions: {
      'es':
          'Sesión contemplativa inspirada en la tradición de Ajna: drone continuo en 221.23 Hz con batimiento Theta (4 Hz), coro vocal OM respiratorio afinado a la octava grave, viento cósmico y gong tibetano.',
      'en':
          'Contemplative session inspired by the Ajna tradition: continuous 221.23 Hz drone with 4 Hz Theta beat, octave-locked breathing OM choir, cosmic wind, and Tibetan gong.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 221.23,
    binauralBeatHz: 4.0,
    droneMix: 0.72,
    droneWarmth: 0.52,
    mantra: NeomMantraVoice.om,
    ommingMix: 0.72,
    ommingCycleSeconds: 10.5,
    atmosphere: NeomAtmosphereType.cosmicWind,
    airMix: 0.36,
    instrument: NeomInstrumentType.tibetanGong,
    instrumentMix: 0.56,
    instrumentIntervalSeconds: 15.0,
    primaryColorValue: 0xFF3F51B5,
    secondaryColorValue: 0xFFFFB300,
    glowColorValue: 0xFF5CE1E6,
    petalCount: 16,
    visualStyle: NeomVortexStyle.ajnaOm,
    centerGlyph: 'ॐ',
    suggestedSpatialMode: NeomSpatialMode.orbit,
    suggestedSpatialIntensity: 0.45,
    suggestedOrbitSpeed: 0.10,
    suggestedBreathRpm: 5.5,
    suggestedVisualMode: NeomAmbientVisualMode.spatial3d,
    suggestedMinutes: 30,
    isPro: false,
  );

  static const rootChakraLam = NeomSoundscapePreset(
    id: 'soundscape-root-lam',
    names: {
      'es': 'Raíz · Muladhara (LAM)',
      'en': 'Root · Muladhara (LAM)',
      'fr': 'Racine · Muladhara (LAM)',
      'de': 'Wurzel · Muladhara (LAM)',
    },
    subtitles: {
      'es': 'Mantra LAM · 194.2 Hz + Theta 4.5 Hz · Gong y Éter Profundo',
      'en': 'LAM Chant · 194.2 Hz + 4.5 Hz Theta · Gong & Deep Ether',
    },
    descriptions: {
      'es':
          'Anclaje sonoro profundo con frecuencia base de 194.18 Hz, coro grave en mantra LAM que respira suavemente sobre un lecho de éter cálido y golpes espaciados de gong de bronce.',
      'en':
          'Deep acoustic grounding at 194.18 Hz with a low LAM chant breathing gently over warm deep ether and spaced bronze gong strikes.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 194.18,
    binauralBeatHz: 4.5,
    droneMix: 0.76,
    droneWarmth: 0.58,
    mantra: NeomMantraVoice.lam,
    ommingMix: 0.70,
    ommingCycleSeconds: 11.5,
    atmosphere: NeomAtmosphereType.deepEther,
    airMix: 0.38,
    instrument: NeomInstrumentType.tibetanGong,
    instrumentMix: 0.60,
    instrumentIntervalSeconds: 16.0,
    primaryColorValue: 0xFFD84315,
    secondaryColorValue: 0xFFFF7043,
    glowColorValue: 0xFFFFAB40,
    petalCount: 4,
    visualStyle: NeomVortexStyle.lotusChakra,
    centerGlyph: 'लं',
    suggestedSpatialMode: NeomSpatialMode.softPan,
    suggestedSpatialIntensity: 0.35,
    suggestedOrbitSpeed: 0.08,
    suggestedBreathRpm: 5.0,
    suggestedVisualMode: NeomAmbientVisualMode.spatial3d,
    suggestedMinutes: 30,
    isPro: false,
  );

  static const solarPlexusRam = NeomSoundscapePreset(
    id: 'soundscape-solar-ram',
    names: {
      'es': 'Plexo Solar · Manipura (RAM)',
      'en': 'Solar Plexus · Manipura (RAM)',
      'fr': 'Plexus Solaire · Manipura (RAM)',
      'de': 'Solarplexus · Manipura (RAM)',
    },
    subtitles: {
      'es': 'Mantra RAM · 126.2 Hz + Alpha 8 Hz · Cuenco y Aire Solar',
      'en': 'RAM Chant · 126.2 Hz + 8 Hz Alpha · Singing Bowl & Wind',
    },
    descriptions: {
      'es':
          'Frecuencia cálida de 126.22 Hz con pulso Alpha (8 Hz), canto abierto RAM, brisa cósmica luminosa y cuencos tibetanos afinados a la quinta armónica.',
      'en':
          'Warm 126.22 Hz carrier with 8 Hz Alpha beat, bright RAM vocal resonance, airy breeze, and singing bowls tuned to the harmonic fifth.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 126.22,
    binauralBeatHz: 8.0,
    droneMix: 0.68,
    droneWarmth: 0.45,
    mantra: NeomMantraVoice.ram,
    ommingMix: 0.66,
    ommingCycleSeconds: 9.5,
    atmosphere: NeomAtmosphereType.cosmicWind,
    airMix: 0.32,
    instrument: NeomInstrumentType.singingBowl,
    instrumentMix: 0.58,
    instrumentIntervalSeconds: 12.5,
    primaryColorValue: 0xFFFFA000,
    secondaryColorValue: 0xFFFFEE58,
    glowColorValue: 0xFFFFD54F,
    petalCount: 10,
    visualStyle: NeomVortexStyle.lotusChakra,
    centerGlyph: 'रं',
    suggestedSpatialMode: NeomSpatialMode.orbit,
    suggestedSpatialIntensity: 0.50,
    suggestedOrbitSpeed: 0.14,
    suggestedBreathRpm: 6.0,
    suggestedVisualMode: NeomAmbientVisualMode.cymatics,
    suggestedMinutes: 20,
    isPro: false,
  );

  static const heartChakraYam = NeomSoundscapePreset(
    id: 'soundscape-heart-yam',
    names: {
      'es': 'Corazón · Anahata (YAM & Flauta)',
      'en': 'Heart · Anahata (YAM & Flute)',
      'fr': 'Cœur · Anahata (YAM & Flûte)',
      'de': 'Herz · Anahata (YAM & Flöte)',
    },
    subtitles: {
      'es': 'Mantra YAM · 136.1 Hz OM + Theta 6 Hz · Flauta Bansuri y Lluvia',
      'en': 'YAM Chant · 136.1 Hz OM + 6 Hz Theta · Bansuri Flute & Rain',
    },
    descriptions: {
      'es':
          'Tónica clásica 136.10 Hz con respiración vocal YAM, lluvia serena y frases lentas de flauta bansuri pentatónica afinadas dinámicamente a la frecuencia base.',
      'en':
          'Classic 136.10 Hz tonic with YAM vocal breath, gentle rain, and slow pentatonic Bansuri flute notes dynamically tuned to the root frequency.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 136.10,
    binauralBeatHz: 6.0,
    droneMix: 0.68,
    droneWarmth: 0.46,
    mantra: NeomMantraVoice.yam,
    ommingMix: 0.60,
    ommingCycleSeconds: 10.0,
    atmosphere: NeomAtmosphereType.softRain,
    airMix: 0.36,
    instrument: NeomInstrumentType.etherealFlute,
    instrumentMix: 0.62,
    instrumentIntervalSeconds: 11.0,
    primaryColorValue: 0xFF00897B,
    secondaryColorValue: 0xFF69F0AE,
    glowColorValue: 0xFFA7FFEB,
    petalCount: 12,
    visualStyle: NeomVortexStyle.sacredStar,
    centerGlyph: 'यं',
    suggestedSpatialMode: NeomSpatialMode.crossfade,
    suggestedSpatialIntensity: 0.40,
    suggestedOrbitSpeed: 0.10,
    suggestedBreathRpm: 5.5,
    suggestedBreathEnabled: true,
    suggestedVisualMode: NeomAmbientVisualMode.spatial3d,
    suggestedMinutes: 30,
    isPro: false,
  );

  static const sacralChakraVam = NeomSoundscapePreset(
    id: 'soundscape-sacral-vam',
    names: {
      'es': 'Sacro · Svadhisthana (VAM)',
      'en': 'Sacral · Svadhisthana (VAM)',
      'fr': 'Sacré · Svadhisthana (VAM)',
      'de': 'Sakral · Svadhisthana (VAM)',
    },
    subtitles: {
      'es': 'Mantra VAM · 210.4 Hz + Theta 6 Hz · Océano y Cuenco',
      'en': 'VAM Chant · 210.4 Hz + 6 Hz Theta · Ocean & Bowl',
    },
    descriptions: {
      'es':
          'Fluidez acuática con marea oceánica lenta, canto resonante VAM y cuencos tibetanos sobre 210.42 Hz para creatividad serena y descanso emocional.',
      'en':
          'Flowing ocean tide, resonant VAM chant, and Himalayan bowls over 210.42 Hz for calm creative flow and relaxation.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 210.42,
    binauralBeatHz: 6.0,
    droneMix: 0.68,
    droneWarmth: 0.48,
    mantra: NeomMantraVoice.vam,
    ommingMix: 0.64,
    ommingCycleSeconds: 10.5,
    atmosphere: NeomAtmosphereType.oceanBreath,
    airMix: 0.42,
    instrument: NeomInstrumentType.singingBowl,
    instrumentMix: 0.54,
    instrumentIntervalSeconds: 13.5,
    primaryColorValue: 0xFFEF6C00,
    secondaryColorValue: 0xFFFFAB40,
    glowColorValue: 0xFFFFCC80,
    petalCount: 6,
    visualStyle: NeomVortexStyle.lotusChakra,
    centerGlyph: 'वं',
    suggestedMinutes: 30,
    isPro: true,
  );

  static const throatChakraHam = NeomSoundscapePreset(
    id: 'soundscape-throat-ham',
    names: {
      'es': 'Garganta · Vishuddha (HAM)',
      'en': 'Throat · Vishuddha (HAM)',
      'fr': 'Gorge · Vishuddha (HAM)',
      'de': 'Hals · Vishuddha (HAM)',
    },
    subtitles: {
      'es': 'Mantra HAM · 141.3 Hz + Alpha 10 Hz · Flauta y Aire Etéreo',
      'en': 'HAM Chant · 141.3 Hz + 10 Hz Alpha · Flute & Cosmic Air',
    },
    descriptions: {
      'es':
          'Espacio claro de expresión y presencia con 141.27 Hz, pulso Alpha (10 Hz), canto aireado HAM, viento suave y melodía libre de flauta bansuri.',
      'en':
          'Clear acoustic space at 141.27 Hz with 10 Hz Alpha pulse, airy HAM chant, gentle wind, and meditative Bansuri flute phrases.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 141.27,
    binauralBeatHz: 10.0,
    droneMix: 0.66,
    droneWarmth: 0.40,
    mantra: NeomMantraVoice.ham,
    ommingMix: 0.62,
    ommingCycleSeconds: 9.8,
    atmosphere: NeomAtmosphereType.cosmicWind,
    airMix: 0.40,
    instrument: NeomInstrumentType.etherealFlute,
    instrumentMix: 0.64,
    instrumentIntervalSeconds: 10.5,
    primaryColorValue: 0xFF00ACC1,
    secondaryColorValue: 0xFF40C4FF,
    glowColorValue: 0xFF84FFFF,
    petalCount: 16,
    visualStyle: NeomVortexStyle.lotusChakra,
    centerGlyph: 'हं',
    suggestedMinutes: 25,
    isPro: true,
  );

  static const crownChakraAum = NeomSoundscapePreset(
    id: 'soundscape-crown-aum',
    names: {
      'es': 'Corona · Sahasrara (AUM 7.83 Hz)',
      'en': 'Crown · Sahasrara (AUM 7.83 Hz)',
      'fr': 'Couronne · Sahasrara (AUM 7.83 Hz)',
      'de': 'Krone · Sahasrara (AUM 7.83 Hz)',
    },
    subtitles: {
      'es': 'Mantra AUM · 172.1 Hz + Schumann 7.83 Hz · Campanas y Éter',
      'en': 'AUM Chant · 172.1 Hz + 7.83 Hz Schumann · Chimes & Ether',
    },
    descriptions: {
      'es':
          'Paisaje espacial silencioso en 172.06 Hz con batimiento 7.83 Hz, ciclo largo AUM (A–U–M), éter profundo y destellos pentatónicos de campanas de cristal.',
      'en':
          'Spacious cosmic stillness at 172.06 Hz with 7.83 Hz beat, slow A-U-M chant cycle, deep ether, and pentatonic crystal chimes.',
    },
    category: NeomSoundscapeCategory.chakras,
    carrierHz: 172.06,
    binauralBeatHz: 7.83,
    droneMix: 0.68,
    droneWarmth: 0.50,
    mantra: NeomMantraVoice.aum,
    ommingMix: 0.65,
    ommingCycleSeconds: 12.0,
    atmosphere: NeomAtmosphereType.deepEther,
    airMix: 0.34,
    instrument: NeomInstrumentType.windChimes,
    instrumentMix: 0.55,
    instrumentIntervalSeconds: 13.0,
    primaryColorValue: 0xFF7E57C2,
    secondaryColorValue: 0xFFE040FB,
    glowColorValue: 0xFFEA80FC,
    petalCount: 24,
    visualStyle: NeomVortexStyle.ajnaOm,
    centerGlyph: 'ॐ',
    suggestedMinutes: 45,
    isPro: true,
  );

  // ═══════════════════════════════════════════════════════════
  //  SLEEP, TEMPLE HARMONY & DEEP FOCUS
  // ═══════════════════════════════════════════════════════════

  static const nocturnalDeltaFlute = NeomSoundscapePreset(
    id: 'soundscape-delta-flute-sleep',
    names: {
      'es': 'Sueño Abisal · Delta y Flauta',
      'en': 'Abyssal Sleep · Delta & Flute',
      'fr': 'Sommeil Profond · Delta & Flûte',
      'de': 'Tiefschlaf · Delta & Flöte',
    },
    subtitles: {
      'es': '174 Hz + Delta 2.5 Hz · Omming Suave · Lluvia y Flauta Nocturna',
      'en': '174 Hz + 2.5 Hz Delta · Soft OM · Rain & Night Flute',
    },
    descriptions: {
      'es':
          'Descenso nocturno sin sobresaltos: drone grave 174 Hz con batimiento Delta (2.5 Hz), omming ultra-suave en registro barítono, lluvia tibia y notas distantes de flauta.',
      'en':
          'Gentle nocturnal descent: deep 174 Hz drone with 2.5 Hz Delta beat, ultra-soft baritone Omming, warm rain, and distant night flute.',
    },
    category: NeomSoundscapeCategory.sleep,
    carrierHz: 174.0,
    binauralBeatHz: 2.5,
    droneMix: 0.74,
    droneWarmth: 0.56,
    mantra: NeomMantraVoice.om,
    ommingMix: 0.44,
    ommingCycleSeconds: 14.0,
    atmosphere: NeomAtmosphereType.softRain,
    airMix: 0.46,
    instrument: NeomInstrumentType.etherealFlute,
    instrumentMix: 0.42,
    instrumentIntervalSeconds: 18.0,
    primaryColorValue: 0xFF1A237E,
    secondaryColorValue: 0xFF00B8D4,
    glowColorValue: 0xFF80D8FF,
    petalCount: 12,
    visualStyle: NeomVortexStyle.auroraRing,
    centerGlyph: 'Δ',
    suggestedSpatialMode: NeomSpatialMode.softPan,
    suggestedSpatialIntensity: 0.25,
    suggestedOrbitSpeed: 0.06,
    suggestedBreathRpm: 4.5,
    suggestedBreathEnabled: true,
    suggestedVisualMode: NeomAmbientVisualMode.fractal,
    suggestedMinutes: 60,
    isPro: false,
  );

  static const temple432Bowls = NeomSoundscapePreset(
    id: 'soundscape-temple-432-bowls',
    names: {
      'es': 'Templo 432 Hz · Cuencos y Viento',
      'en': '432 Hz Temple · Bowls & Wind',
      'fr': 'Temple 432 Hz · Bols & Vent',
      'de': '432 Hz Tempel · Klangschalen',
    },
    subtitles: {
      'es': '432 Hz + Theta 6 Hz · Omming 108 Hz · Cuenco Tibetano',
      'en': '432 Hz + 6 Hz Theta · 108 Hz OM · Singing Bowl',
    },
    descriptions: {
      'es':
          'Afinación clásica de 432 Hz con coro OM bloqueado exactamente en su subarmónico 108 Hz (1/4), viento de montaña y cuencos tibetanos resonando en cámara estéreo.',
      'en':
          'Classic 432 Hz tuning with OM choir locked to its exact 108 Hz sub-harmonic (1/4), mountain breeze, and stereo Himalayan singing bowls.',
    },
    category: NeomSoundscapeCategory.sacred,
    carrierHz: 432.0,
    binauralBeatHz: 6.0,
    droneMix: 0.62,
    droneWarmth: 0.50,
    mantra: NeomMantraVoice.om,
    ommingMix: 0.68,
    ommingCycleSeconds: 11.0,
    atmosphere: NeomAtmosphereType.cosmicWind,
    airMix: 0.35,
    instrument: NeomInstrumentType.singingBowl,
    instrumentMix: 0.64,
    instrumentIntervalSeconds: 12.0,
    primaryColorValue: 0xFFC68A12,
    secondaryColorValue: 0xFFFFD54F,
    glowColorValue: 0xFFFFF176,
    petalCount: 16,
    visualStyle: NeomVortexStyle.sacredStar,
    centerGlyph: '432',
    suggestedSpatialMode: NeomSpatialMode.orbit,
    suggestedSpatialIntensity: 0.52,
    suggestedOrbitSpeed: 0.12,
    suggestedBreathRpm: 5.5,
    suggestedVisualMode: NeomAmbientVisualMode.cymatics,
    suggestedMinutes: 45,
    isPro: true,
  );

  static const cosmicIrisGamma = NeomSoundscapePreset(
    id: 'soundscape-cosmic-iris-gamma',
    names: {
      'es': 'Ojo Cósmico · Gamma 40 Hz y Gong',
      'en': 'Cosmic Iris · 40 Hz Gamma & Gong',
      'fr': 'Iris Cosmique · Gamma 40 Hz',
      'de': 'Kosmisches Auge · 40 Hz Gamma',
    },
    subtitles: {
      'es': '200 Hz + Gamma 40 Hz · Coro AUM · Gong y Viento Cósmico',
      'en': '200 Hz + 40 Hz Gamma · AUM Choir · Gong & Cosmic Wind',
    },
    descriptions: {
      'es':
          'Atención lúcida y presencia visual: portadora 200 Hz con pulso binaural Gamma de 40 Hz, coro AUM estable en 100 Hz, gong profundo y visual de iris cósmico reactivo.',
      'en':
          'Lucid attention and visual focus: 200 Hz carrier with 40 Hz Gamma binaural beat, 100 Hz AUM choir, deep gong, and reactive cosmic iris.',
    },
    category: NeomSoundscapeCategory.focus,
    carrierHz: 200.0,
    binauralBeatHz: 40.0,
    droneMix: 0.66,
    droneWarmth: 0.42,
    mantra: NeomMantraVoice.aum,
    ommingMix: 0.54,
    ommingCycleSeconds: 9.0,
    atmosphere: NeomAtmosphereType.cosmicWind,
    airMix: 0.30,
    instrument: NeomInstrumentType.tibetanGong,
    instrumentMix: 0.52,
    instrumentIntervalSeconds: 18.0,
    primaryColorValue: 0xFF0091EA,
    secondaryColorValue: 0xFFFF6D00,
    glowColorValue: 0xFF40C4FF,
    petalCount: 24,
    visualStyle: NeomVortexStyle.cosmicIris,
    centerGlyph: 'γ',
    suggestedSpatialMode: NeomSpatialMode.orbit,
    suggestedSpatialIntensity: 0.62,
    suggestedOrbitSpeed: 0.20,
    suggestedBreathRpm: 6.5,
    suggestedVisualMode: NeomAmbientVisualMode.fractal,
    suggestedMinutes: 25,
    isPro: true,
  );

  static const List<NeomSoundscapePreset> all = [
    thirdEyeOm,
    rootChakraLam,
    solarPlexusRam,
    heartChakraYam,
    nocturnalDeltaFlute,
    sacralChakraVam,
    throatChakraHam,
    crownChakraAum,
    temple432Bowls,
    cosmicIrisGamma,
  ];

  static List<NeomSoundscapePreset> get free =>
      all.where((p) => !p.isPro).toList(growable: false);

  static List<NeomSoundscapePreset> get pro =>
      all.where((p) => p.isPro).toList(growable: false);

  static NeomSoundscapePreset? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}
