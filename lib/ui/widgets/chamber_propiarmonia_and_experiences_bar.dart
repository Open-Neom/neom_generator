import 'package:flutter/material.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../engine/audio/neom_propiarmonia_tracker.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_soundscape_catalog_page.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';

/// Compact live Propiarmonía ("Omming") practice strip for Cámara Neom.
///
/// Tracks how long the user vocalizes sustained OM chanting during meditation
/// **without altering the active root frequency**, showing live active time,
/// session percentage, phrase count, and octave-invariant vocal harmony.
class ChamberPropiarmoniaBar extends StatelessWidget {
  final NeomGeneratorController controller;

  const ChamberPropiarmoniaBar({super.key, required this.controller});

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
      final accent = singing
          ? const Color(0xFF00E676)
          : tracking
              ? const Color(0xFF5CE1E6)
              : const Color(0xFF80CBC4);

      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: singing ? 0.18 : (tracking ? 0.11 : 0.06)),
          borderRadius: BorderRadius.circular(12),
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
              size: 17,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tracking || snap.totalOmmingSeconds > 0
                        ? 'Propiarmonía · ॐ ${snap.formattedOmmingTime} (${snap.ommingPercent}%)'
                        : (isEs
                              ? 'Propiarmonía · Medir Omming'
                              : 'Propiarmonía · Track Omming'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    tracking
                        ? (singing
                              ? (isEs
                                    ? 'Omming activo · ${snap.ommingPhraseCount} cantos · Armonía ${(snap.harmonicResonance * 100).round()}%'
                                    : 'Omming detected · ${snap.ommingPhraseCount} chants · Harmony ${(snap.harmonicResonance * 100).round()}%')
                              : (isEs
                                    ? 'Escuchando tu OM sin cambiar ${controller.currentFreq.value.toStringAsFixed(0)} Hz...'
                                    : 'Listening for OM without changing ${controller.currentFreq.value.toStringAsFixed(0)} Hz...'))
                        : (isEs
                              ? 'Mide tu tiempo de canto OM sin alterar tu frecuencia'
                              : 'Measure OM chanting time without altering your Hz'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            if (snap.totalOmmingSeconds > 0 && !tracking)
              IconButton(
                tooltip: isEs ? 'Reiniciar contador' : 'Reset counter',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white54,
                  size: 16,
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              icon: Icon(
                tracking ? Icons.stop_rounded : Icons.mic_none_rounded,
                size: 14,
              ),
              label: Text(
                tracking
                    ? (isEs ? 'Detener' : 'Stop')
                    : (isEs ? 'Medir' : 'Track'),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    final items = [
      (
        icon: Icons.view_in_ar_rounded,
        label: isEs ? 'Espacio 3D' : '3D Space',
        color: const Color(0xFF64FFDA),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.spatial3d},
        ),
      ),
      (
        icon: Icons.spa_rounded,
        label: isEs ? 'Mandalas & OM' : 'Mandala & OM',
        color: const Color(0xFFFFB74D),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.mandala},
        ),
      ),
      (
        icon: Icons.blur_on_rounded,
        label: isEs ? 'Fractales' : 'Fractals',
        color: const Color(0xFFBA68C8),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.fractal},
        ),
      ),
      (
        icon: Icons.grain_rounded,
        label: isEs ? 'Cimática' : 'Cymatics',
        color: const Color(0xFF4FC3F7),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.cymatics},
        ),
      ),
      (
        icon: Icons.auto_awesome_rounded,
        label: isEs ? 'Todas →' : 'All →',
        color: Colors.amberAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.chamberExperiences),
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
