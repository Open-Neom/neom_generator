import 'package:flutter/material.dart';
import 'package:sint/sint.dart';

import '../../engine/audio/neom_propiarmonia_tracker.dart';
import '../../engine/neom_breath_engine.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_soundscape_catalog_page.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import 'chamber_cinema_view.dart';

/// Launches the Living Experience / 3D Sanctuary (`NeomSoundscapePlayerPage`)
/// seeded with Cámara Neom's live frequency, binaural beat, spatial panning,
/// and breathing settings so transitioning from the dial feels seamless.
void launchChamberLivingExperience(
  NeomGeneratorController controller, {
  NeomAmbientVisualMode? mode,
}) {
  NeomAmbientVisualMode targetMode = mode ?? NeomAmbientVisualMode.spatial3d;
  if (mode == null) {
    try {
      targetMode = controller.centerVisualMode.value ??
          controller.preferredLivingVisualMode.value;
    } catch (_) {
      targetMode = NeomAmbientVisualMode.spatial3d;
    }
  }
  final args = <String, dynamic>{
    'visualMode': targetMode,
    'fromChamber': true,
  };
  try {
    args['presetId'] = controller.centerPortalPresetId.value;
    args['wasPlaying'] = controller.isPlaying.value;
    args['carrierHz'] = controller.effectiveFrequency;
    args['binauralBeatHz'] = controller.currentBeat.value;
    args['volume'] = controller.currentVol.value;
    args['spatialMode'] = controller.spatialMode.value;
    args['spatialIntensity'] = controller.spatialIntensity.value;
    args['orbitSpeed'] = controller.orbitSpeed.value;
    args['breathEnabled'] = controller.breathMode.value != NeomBreathMode.off;
    args['breathRpm'] = controller.breathRate.value;
    args['breathDepth'] = controller.breathDepth.value;
    args['ambientOmmingEnabled'] = controller.ambientOmmingEnabled.value;
    args['ambientAirEnabled'] = controller.ambientAirEnabled.value;
    args['ambientInstrumentEnabled'] =
        controller.ambientInstrumentEnabled.value;
    args['ambientOmmingMix'] = controller.ambientOmmingMix.value;
    args['ambientAirMix'] = controller.ambientAirMix.value;
    args['ambientInstrumentMix'] = controller.ambientInstrumentMix.value;
    args['ambientMantra'] = controller.ambientMantra.value;
    args['ambientAtmosphere'] = controller.ambientAtmosphere.value;
    args['ambientInstrument'] = controller.ambientInstrument.value;
  } catch (_) {
    // Lightweight test fakes may omit optional audio/spatial fields.
  }
  Sint.toNamed(NeomSoundscapeRoutes.player, arguments: args);
}

/// Compact live Propiarmonía ("Omming") practice strip for Cámara Neom.
///
/// Tracks how long the user vocalizes sustained OM chanting during meditation
/// **without altering the active root frequency**, showing live active time,
/// session percentage, phrase count, and octave-invariant vocal harmony.
class ChamberPropiarmoniaBar extends StatelessWidget {
  final NeomGeneratorController controller;
  final bool compact;

  const ChamberPropiarmoniaBar({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    // Guard against lightweight test fakes implementing NeomGeneratorController
    // via noSuchMethod without Propiarmonía observables.
    final RxBool trackingRx;
    final Rx<NeomPropiarmoniaSnapshot> snapRx;
    try {
      trackingRx = controller.isTrackingOmming;
      snapRx = controller.propiarmoniaSnapshot;
    } on NoSuchMethodError {
      return const SizedBox.shrink();
    }
    return Obx(() {
      final tracking = trackingRx.value;
      final snap = snapRx.value;
      final singing = snap.isOmmingNow;
      final hasOmming = snap.hasOmmingActivity;

      bool opticalOn = false;
      bool opticalSupported = false;
      double breathRpm = 0.0;
      bool breathingNow = false;
      try {
        opticalOn = controller.opticalBreathEnabled.value;
        opticalSupported = controller.opticalBreathTracker.isSupported;
        final optSnap = controller.opticalBreathSnapshot.value;
        breathRpm = controller.activeBreathRpm;
        breathingNow = snap.isBreathActive || optSnap.isInhaling;
      } catch (_) {}

      final accent = singing
          ? const Color(0xFF00E676)
          : opticalOn && breathRpm >= 4.0
              ? const Color(0xFF4FC3F7)
              : tracking
                  ? const Color(0xFF5CE1E6)
                  : const Color(0xFF80CBC4);

      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: EdgeInsets.only(top: compact ? 4 : 6),
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: singing ? 0.18 : (tracking ? 0.11 : 0.06)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: accent.withValues(alpha: singing ? 0.80 : (tracking ? 0.48 : 0.22)),
          ),
        ),
        child: Row(
          children: [
            Icon(
              singing
                  ? Icons.graphic_eq_rounded
                  : Icons.self_improvement_rounded,
              color: accent,
              size: compact ? 15 : 17,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hasOmming
                        ? 'Propiarmonía · ॐ ${snap.formattedOmmingTime} (${snap.ommingPercent}%)'
                        : tracking
                            ? (isEs
                                  ? 'Propiarmonía · Midiendo Omming'
                                  : 'Propiarmonía · Measuring Omming')
                            : (isEs
                                  ? 'Propiarmonía · Omming automático'
                                  : 'Propiarmonía · Auto Omming'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 11 : 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!compact)
                    Text(
                      tracking
                          ? (singing
                                ? (isEs
                                      ? 'Omming activo · ${snap.ommingPhraseCount} cantos · Armonía ${(snap.harmonicResonance * 100).round()}%'
                                      : 'Omming detected · ${snap.ommingPhraseCount} chants · Harmony ${(snap.harmonicResonance * 100).round()}%')
                                : (isEs
                                      ? 'Escuchando desde el inicio · si no cantas OM se descarta'
                                      : 'Listening from start · discarded if no OM chanting'))
                          : hasOmming
                              ? (isEs
                                    ? '${snap.ommingPhraseCount} cantos OM registrados · Armonía ${(snap.harmonicResonance * 100).round()}%'
                                    : '${snap.ommingPhraseCount} OM chants recorded · Harmony ${(snap.harmonicResonance * 100).round()}%')
                              : (isEs
                                    ? 'Se mide al iniciar la sesión sin alterar tu frecuencia'
                                    : 'Measured automatically on start without altering Hz'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                    ),
                ],
              ),
            ),
            if (breathRpm >= 4.0) ...[
              Container(
                key: const ValueKey('chamber-live-breath-pill'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF4FC3F7)
                      .withValues(alpha: breathingNow ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF4FC3F7).withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.air_rounded,
                      size: 11.5,
                      color: Color(0xFF81D4FA),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${breathRpm.toStringAsFixed(1)} rpm',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Courier',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (opticalSupported)
              Tooltip(
                message: opticalOn
                    ? (isEs
                          ? 'Detener respiración por webcam (local)'
                          : 'Stop webcam breathing sensor (local)')
                    : (isEs
                          ? 'Medir respiración con webcam (100% local, sin grabar)'
                          : 'Measure breathing via webcam (100% local, no recording)'),
                child: IconButton(
                  key: const ValueKey('chamber-optical-breath-toggle'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  icon: Icon(
                    opticalOn
                        ? Icons.videocam_rounded
                        : Icons.videocam_outlined,
                    color: opticalOn
                        ? const Color(0xFF4FC3F7)
                        : Colors.white54,
                    size: 15.5,
                  ),
                  onPressed: controller.toggleOpticalBreath,
                ),
              ),
            if (hasOmming && !tracking)
              IconButton(
                tooltip: isEs ? 'Descartar medición' : 'Discard measurement',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white54,
                  size: 15,
                ),
                onPressed: controller.resetOmmingPractice,
              ),
            const SizedBox(width: 4),
            FilledButton.tonalIcon(
              key: const ValueKey('chamber-propiarmonia-toggle'),
              onPressed: controller.toggleOmmingPractice,
              style: FilledButton.styleFrom(
                backgroundColor: tracking
                    ? Colors.redAccent.withValues(alpha: 0.85)
                    : accent.withValues(alpha: 0.24),
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: Size(0, compact ? 28 : 34),
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 2 : 4,
                ),
              ),
              icon: Icon(
                tracking ? Icons.stop_rounded : Icons.mic_none_rounded,
                size: 13.5,
              ),
              label: Text(
                tracking
                    ? (isEs ? 'Pausar' : 'Pause')
                    : (isEs ? 'Medir' : 'Track'),
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Prominent, vibrant Experiencias launcher strip placed directly inside
/// Cámara Neom so Espacio 3D, Mandalas, Fractales, and Cimática are never hidden.
class ChamberExperiencesSpotlight extends StatelessWidget {
  final NeomGeneratorController controller;

  const ChamberExperiencesSpotlight({super.key, required this.controller});

  void _selectCenterMode(NeomAmbientVisualMode? mode) {
    try {
      controller.setCenterVisualMode(mode);
    } catch (_) {
      launchChamberLivingExperience(controller, mode: mode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final items = [
      (
        icon: Icons.hub_rounded,
        label: isEs ? 'ॐ Cibernético' : 'ॐ Cybernetic',
        color: const Color(0xFF0095B6),
        onTap: () => _selectCenterMode(null),
      ),
      for (final mode in NeomAmbientVisualMode.values)
        (
          icon: mode.icon,
          label: mode.label(locale),
          color: mode.accentColor,
          onTap: () => _selectCenterMode(mode),
        ),
      (
        icon: Icons.fullscreen_rounded,
        label: isEs ? 'Inmersión ⛶' : 'Immersion ⛶',
        color: Colors.amberAccent,
        onTap: () => setCinemaModeSafe(controller, true),
      ),
    ];

    return Container(
      key: const ValueKey('chamber-experiences-spotlight'),
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A1B3A).withValues(alpha: 0.78),
            const Color(0xFF0E2534).withValues(alpha: 0.72),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF64FFDA).withValues(alpha: 0.34),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                color: Colors.amberAccent,
                size: 14,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isEs
                      ? 'EXPERIENCIAS VIVAS · ESPACIO 3D, MANDALAS, FRACTALES Y CIMÁTICA'
                      : 'LIVING EXPERIENCES · 3D SPACE, MANDALAS, FRACTALS & CYMATICS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: item.onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: item.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: item.color.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(item.icon, size: 13.5, color: item.color),
                            const SizedBox(width: 5),
                            Text(
                              item.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
