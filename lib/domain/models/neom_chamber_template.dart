import 'package:flutter/material.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../../ui/soundscape/neom_soundscape_visual_registry.dart';

/// Complete 1-tap experience template for Cámara Neom combining a living
/// visual scene, sacred symbol/color palette, acoustic carrier & binaural beat,
/// and curated real-time soundscape layers — while leaving every parameter
/// freely editable afterwards.
class NeomChamberTemplate {
  final String id;
  final String nameEs;
  final String nameEn;
  final String subtitleEs;
  final String subtitleEn;
  final IconData icon;
  final Color accent;
  final NeomAmbientVisualMode? visualMode;
  final String symbolPresetId;
  final bool useCustomSymbol;
  final double carrierHz;
  final double binauralBeatHz;
  final bool enableOmming;
  final NeomMantraVoice mantra;
  final bool enableAir;
  final NeomAtmosphereType atmosphere;
  final bool enableInstrument;
  final NeomInstrumentType instrument;
  final bool enableHarmonic;
  final NeomHarmonicPadType harmonicPad;
  final bool enablePulse;
  final NeomOrganicPulseType organicPulse;
  final bool enableSparkle;
  final NeomSparkleLayerType sparkleLayer;
  final bool enableAutoJourney;

  const NeomChamberTemplate({
    required this.id,
    required this.nameEs,
    required this.nameEn,
    required this.subtitleEs,
    required this.subtitleEn,
    required this.icon,
    required this.accent,
    required this.visualMode,
    required this.symbolPresetId,
    this.useCustomSymbol = true,
    required this.carrierHz,
    required this.binauralBeatHz,
    this.enableOmming = false,
    this.mantra = NeomMantraVoice.om,
    this.enableAir = false,
    this.atmosphere = NeomAtmosphereType.cosmicWind,
    this.enableInstrument = false,
    this.instrument = NeomInstrumentType.tibetanGong,
    this.enableHarmonic = false,
    this.harmonicPad = NeomHarmonicPadType.tanpura,
    this.enablePulse = false,
    this.organicPulse = NeomOrganicPulseType.heartbeat,
    this.enableSparkle = false,
    this.sparkleLayer = NeomSparkleLayerType.caveDrops,
    this.enableAutoJourney = false,
  });

  String label(String locale) => locale == 'es' ? nameEs : nameEn;
  String subtitle(String locale) => locale == 'es' ? subtitleEs : subtitleEn;

  static final List<NeomChamberTemplate> curated = [
    NeomChamberTemplate(
      id: 'tpl-calma-432',
      nameEs: 'Calma 432',
      nameEn: 'Calm 432',
      subtitleEs: '432 Hz · Theta 6 Hz · Geometría + Tanpura',
      subtitleEn: '432 Hz · 6 Hz Theta · Sacred Geo + Tanpura',
      icon: Icons.hexagon_outlined,
      accent: const Color(0xFFFFD54F),
      visualMode: NeomAmbientVisualMode.sacredGeometry,
      symbolPresetId: NeomSoundscapeCatalog.temple432Bowls.id,
      carrierHz: 432.0,
      binauralBeatHz: 6.0,
      enableAir: true,
      atmosphere: NeomAtmosphereType.cosmicWind,
      enableHarmonic: true,
      harmonicPad: NeomHarmonicPadType.tanpura,
    ),
    NeomChamberTemplate(
      id: 'tpl-omming-ajna',
      nameEs: 'Omming Ajna',
      nameEn: 'Ajna Omming',
      subtitleEs: '221.2 Hz · Theta 4 Hz · Mandala + Coro OM',
      subtitleEn: '221.2 Hz · 4 Hz Theta · Mandala + OM Choir',
      icon: Icons.spa_rounded,
      accent: const Color(0xFF5CE1E6),
      visualMode: NeomAmbientVisualMode.mandala,
      symbolPresetId: NeomSoundscapeCatalog.thirdEyeOm.id,
      carrierHz: 221.23,
      binauralBeatHz: 4.0,
      enableOmming: true,
      mantra: NeomMantraVoice.om,
      enableInstrument: true,
      instrument: NeomInstrumentType.tibetanGong,
    ),
    NeomChamberTemplate(
      id: 'tpl-sueno-aurora',
      nameEs: 'Sueño Aurora',
      nameEn: 'Aurora Sleep',
      subtitleEs: '174 Hz · Delta 2.5 Hz · Aurora + Lluvia',
      subtitleEn: '174 Hz · 2.5 Hz Delta · Aurora + Rain',
      icon: Icons.waves_rounded,
      accent: const Color(0xFF69F0AE),
      visualMode: NeomAmbientVisualMode.aurora,
      symbolPresetId: NeomSoundscapeCatalog.nocturnalDeltaFlute.id,
      carrierHz: 174.0,
      binauralBeatHz: 2.5,
      enableAir: true,
      atmosphere: NeomAtmosphereType.softRain,
      enablePulse: true,
      organicPulse: NeomOrganicPulseType.breathWave,
    ),
    NeomChamberTemplate(
      id: 'tpl-estanque-zen',
      nameEs: 'Estanque Zen',
      nameEn: 'Zen Pond',
      subtitleEs: '136.1 Hz · 7.83 Hz · Gotas + Flauta',
      subtitleEn: '136.1 Hz · 7.83 Hz · Drops + Flute',
      icon: Icons.water_drop_outlined,
      accent: const Color(0xFF40C4FF),
      visualMode: NeomAmbientVisualMode.waterRipples,
      symbolPresetId: NeomSoundscapeCatalog.heartChakraYam.id,
      carrierHz: 136.1,
      binauralBeatHz: 7.83,
      enableInstrument: true,
      instrument: NeomInstrumentType.etherealFlute,
      enableSparkle: true,
      sparkleLayer: NeomSparkleLayerType.caveDrops,
    ),
    NeomChamberTemplate(
      id: 'tpl-foco-gamma',
      nameEs: 'Foco Gamma',
      nameEn: 'Gamma Focus',
      subtitleEs: '200 Hz · Gamma 40 Hz · Red Neuronal',
      subtitleEn: '200 Hz · 40 Hz Gamma · Neural Net',
      icon: Icons.hub_outlined,
      accent: const Color(0xFF7C4DFF),
      visualMode: NeomAmbientVisualMode.neuralConstellation,
      symbolPresetId: NeomSoundscapeCatalog.cosmicIrisGamma.id,
      carrierHz: 200.0,
      binauralBeatHz: 40.0,
      enableHarmonic: true,
      harmonicPad: NeomHarmonicPadType.crystalFifth,
      enablePulse: true,
      organicPulse: NeomOrganicPulseType.shamanicDrum,
    ),
    NeomChamberTemplate(
      id: 'tpl-viaje-cosmico',
      nameEs: 'Viaje Cósmico',
      nameEn: 'Cosmic Journey',
      subtitleEs: '288 Hz · Alpha 8 Hz · Nebulosa + Viaje Auto',
      subtitleEn: '288 Hz · 8 Hz Alpha · Nebula + Auto Journey',
      icon: Icons.auto_awesome_rounded,
      accent: const Color(0xFFCE93D8),
      visualMode: NeomAmbientVisualMode.cosmicNebula,
      symbolPresetId: NeomSoundscapeCatalog.crownChakraAum.id,
      carrierHz: 288.0,
      binauralBeatHz: 8.0,
      enableAir: true,
      atmosphere: NeomAtmosphereType.deepEther,
      enableSparkle: true,
      sparkleLayer: NeomSparkleLayerType.starlight,
      enableAutoJourney: true,
    ),
  ];
}
