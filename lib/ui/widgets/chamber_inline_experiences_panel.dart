import 'dart:math';

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_mandala_vortex_painter.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import 'chamber_propiarmonia_and_experiences_bar.dart';
import 'visual_animation.dart';

/// Right-column inline Living Experiences studio for Cámara Neom Web.
///
/// Renders a live, frequency-reactive visual stage right beside the chamber
/// dial (Espacio 3D, Mandala, Fractales, Cimática) plus direct 1-click
/// launchers to every visual experience without leaving or navigating through
/// an extra hub screen.
class ChamberInlineExperiencesPanel extends StatefulWidget {
  final NeomGeneratorController controller;

  const ChamberInlineExperiencesPanel({
    super.key,
    required this.controller,
  });

  @override
  State<ChamberInlineExperiencesPanel> createState() =>
      _ChamberInlineExperiencesPanelState();
}

class _ChamberInlineExperiencesPanelState
    extends State<ChamberInlineExperiencesPanel> {
  late NeomAmbientVisualMode _previewMode;
  double _elapsedAccum = 0.0;
  double _lastClockVal = 0.0;

  @override
  void initState() {
    super.initState();
    _previewMode = NeomSoundscapeVisualRegistry.supports(
      NeomAmbientVisualMode.spatial3d,
    )
        ? NeomAmbientVisualMode.spatial3d
        : NeomAmbientVisualMode.mandala;
  }

  NeomSoundscapePreset _closestPreset(double hz) {
    final presets = NeomSoundscapeCatalog.all;
    NeomSoundscapePreset best = presets.first;
    double minDiff = (best.carrierHz - hz).abs();
    for (final p in presets) {
      final diff = (p.carrierHz - hz).abs();
      if (diff < minDiff) {
        minDiff = diff;
        best = p;
      }
    }
    return best;
  }

  NeomSpatialMode _safeSpatialMode() {
    try {
      return widget.controller.spatialMode.value;
    } catch (_) {
      return NeomSpatialMode.orbit;
    }
  }

  double _safeSpatialIntensity() {
    try {
      return widget.controller.spatialIntensity.value;
    } catch (_) {
      return 0.45;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final controller = widget.controller;

    final previewModes = [
      NeomAmbientVisualMode.spatial3d,
      NeomAmbientVisualMode.mandala,
      NeomAmbientVisualMode.fractal,
      NeomAmbientVisualMode.cymatics,
    ];

    final tiles = [
      (
        icon: Icons.view_in_ar_rounded,
        label: isEs ? 'Espacio 3D' : '3D Space',
        color: const Color(0xFF64FFDA),
        onTap: () => launchChamberLivingExperience(
          controller,
          mode: NeomAmbientVisualMode.spatial3d,
        ),
      ),
      (
        icon: Icons.spa_rounded,
        label: isEs ? 'Mandalas' : 'Mandalas',
        color: const Color(0xFFFFB74D),
        onTap: () => launchChamberLivingExperience(
          controller,
          mode: NeomAmbientVisualMode.mandala,
        ),
      ),
      (
        icon: Icons.blur_on_rounded,
        label: isEs ? 'Fractales' : 'Fractals',
        color: const Color(0xFFBA68C8),
        onTap: () => Sint.toNamed(
          AppRouteConstants.fractalFullscreen,
          arguments: controller.painterEngine,
        ),
      ),
      (
        icon: Icons.grain_rounded,
        label: isEs ? 'Cimática' : 'Cymatics',
        color: const Color(0xFF4FC3F7),
        onTap: () => Sint.toNamed(
          AppRouteConstants.neomaticsFullscreen,
          arguments: controller.painterEngine,
        ),
      ),
      (
        icon: Icons.scatter_plot_rounded,
        label: 'NeuroFlocking',
        color: const Color(0xFF4DD0E1),
        onTap: () => Sint.toNamed(
          AppRouteConstants.flockingFullscreen,
          arguments: controller.painterEngine,
        ),
      ),
      (
        icon: Icons.flare_rounded,
        label: 'NeuroMandala',
        color: const Color(0xFFF06292),
        onTap: () => Sint.toNamed(
          AppRouteConstants.neuromandalaFullscreen,
          arguments: controller.painterEngine,
        ),
      ),
      (
        icon: Icons.air_rounded,
        label: isEs ? 'Respiración' : 'Breathing',
        color: const Color(0xFF80CBC4),
        onTap: () => Sint.toNamed(
          AppRouteConstants.breathingFullscreen,
          arguments: controller.painterEngine,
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
      key: const ValueKey('chamber-web-inline-experiences'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 13,
                color: Colors.amberAccent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isEs ? 'EXPERIENCIAS VIVAS' : 'LIVING EXPERIENCES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Tooltip(
                message: isEs
                    ? 'Abrir vista inmersiva en pantalla completa'
                    : 'Open fullscreen immersive experience',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => launchChamberLivingExperience(
                    controller,
                    mode: _previewMode,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF64FFDA).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF64FFDA).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.open_in_full_rounded,
                          size: 11,
                          color: Color(0xFF64FFDA),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isEs ? 'Ampliar' : 'Expand',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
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
          const SizedBox(height: 8),

          // ── Live Reactive Preview Stage ──
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                constraints: const BoxConstraints(minHeight: 110),
                decoration: BoxDecoration(
                  color: const Color(0xFF070914),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => launchChamberLivingExperience(
                          controller,
                          mode: _previewMode,
                        ),
                        child: VisualAnimation(
                          active: true,
                          respectReducedMotion: false,
                          duration: const Duration(seconds: 12),
                          builder: (context, clock, _) => AnimatedBuilder(
                            animation: clock,
                            builder: (context, _) {
                              final delta = clock.value >= _lastClockVal
                                  ? (clock.value - _lastClockVal)
                                  : (1.0 - _lastClockVal + clock.value);
                              _lastClockVal = clock.value;
                              _elapsedAccum += delta * 12.0;

                              return Obx(() {
                                final hz = controller.currentFreq.value;
                                final beat = controller.currentBeat.value;
                                final playing = controller.isPlaying.value;
                                final preset = _closestPreset(hz);
                                final t = _elapsedAccum;
                                final beatPhase =
                                    t * max(0.5, beat) * 2 * pi;

                                final visualState = NeomAmbientVisualState(
                                  mode: _previewMode,
                                  preset: preset,
                                  carrierHz: hz,
                                  binauralBeatHz: beat,
                                  timeSeconds: t,
                                  isPlaying: playing,
                                  ommingLevel: playing ? 0.42 : 0.18,
                                  beatPhase: beatPhase,
                                  breathValue: 0.5 + 0.5 * sin(t * 0.7),
                                  spatialMode: _safeSpatialMode(),
                                  spatialIntensity: _safeSpatialIntensity(),
                                  orbitPhase: t * 0.55,
                                );

                                final injected =
                                    NeomSoundscapeVisualRegistry.supports(
                                      _previewMode,
                                    )
                                        ? NeomSoundscapeVisualRegistry
                                            .ambientBuilder
                                            ?.call(context, visualState)
                                        : null;

                                if (injected != null) {
                                  return RepaintBoundary(child: injected);
                                }

                                return RepaintBoundary(
                                  child: CustomPaint(
                                    painter: NeomMandalaVortexPainter(
                                      timeSeconds: t,
                                      primaryColor: visualState.primaryColor,
                                      secondaryColor:
                                          visualState.secondaryColor,
                                      glowColor: visualState.glowColor,
                                      petalCount: preset.petalCount,
                                      style: preset.visualStyle,
                                      centerGlyph: preset.centerGlyph,
                                      ommingLevel: playing ? 0.5 : 0.2,
                                      beatPhase: beatPhase,
                                      simplified: true,
                                    ),
                                    size: Size.infinite,
                                  ),
                                );
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    // Top-left live sync badge
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Obx(
                        () => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Text(
                            '${controller.currentFreq.value.toStringAsFixed(0)} Hz · ${controller.currentBeat.value.toStringAsFixed(1)} Hz',
                            style: const TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 9.5,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom mode switcher pills
                    Positioned(
                      left: 6,
                      right: 6,
                      bottom: 6,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final mode in previewModes)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () =>
                                      setState(() => _previewMode = mode),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _previewMode == mode
                                          ? AppColor.bondiBlue.withValues(
                                              alpha: 0.85,
                                            )
                                          : Colors.black.withValues(
                                              alpha: 0.55,
                                            ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _previewMode == mode
                                            ? Colors.white54
                                            : Colors.white24,
                                      ),
                                    ),
                                    child: Text(
                                      mode.label(locale),
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: _previewMode == mode
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: _previewMode == mode
                                            ? Colors.white
                                            : Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ── Direct 1-Click Experience Launcher Grid ──
          Expanded(
            flex: 5,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final singleCol =
                    constraints.maxWidth < 210 ||
                    MediaQuery.textScalerOf(context).scale(12) > 18;
                final cols = singleCol ? 1 : 2;
                final tileWidth =
                    ((constraints.maxWidth - (cols - 1) * 6) / cols)
                        .clamp(90.0, 400.0);
                return SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final item in tiles)
                        SizedBox(
                          width: tileWidth,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: item.onTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: item.color.withValues(alpha: 0.34),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 14,
                                    color: item.color,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
