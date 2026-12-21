import 'dart:math';

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:sint/sint.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../utils/constants/neom_generator_constants.dart';
import '../../utils/constants/neom_slider_constants.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_mandala_vortex_painter.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import 'chamber_controls.dart';
import 'chamber_settings_sheet.dart';
import 'neom_sacred_glyph.dart';
import 'visual_animation.dart';

/// Safe readers for lightweight controller fakes used in layout widget tests.
NeomAmbientVisualMode? readCenterVisualMode(NeomGeneratorController c) {
  try {
    return c.centerVisualMode.value;
  } catch (_) {
    // Keep enclosing Obx subscribed cleanly on lightweight test fakes.
    c.isPlaying.value;
    return null;
  }
}

bool readUseCustomCenterSymbol(NeomGeneratorController c) {
  try {
    return c.useCustomCenterSymbol.value;
  } catch (_) {
    return false;
  }
}

NeomSoundscapePreset readCenterPortalPreset(NeomGeneratorController c) {
  try {
    return NeomSoundscapeCatalog.byId(c.centerPortalPresetId.value) ??
        NeomSoundscapeCatalog.thirdEyeOm;
  } catch (_) {
    return NeomSoundscapeCatalog.thirdEyeOm;
  }
}

void cycleCenterPortalSafe(NeomGeneratorController c, int delta) {
  try {
    c.cycleCenterVisualMode(delta);
  } catch (_) {}
}

/// Transformable centerpiece circular dial for Cámara Neom (Web & Mobile).
///
/// - Default (`centerVisualMode == null && !useCustomCenterSymbol`): renders the
///   iconic Cybernetic OM template with the 4 concentric frequency/3D rings and
///   neon `ॐ` playback button.
/// - Living Visual templates (`Espacio 3D`, `Mandala`, `Fractales`, `Cimática`,
///   `NeuroFlocking`, `NeuroMandala`) or any user-selected sacred symbol: renders
///   the live frequency-reactive animation **directly inside the circular dial**,
///   tinted with the chosen symbol's color palette, while preserving all 4
///   concentric sliders around the perimeter and beat-synced center playback.
class ChamberCenterPortalDial extends StatefulWidget {
  final NeomGeneratorController controller;
  final double size;
  final Key dialKey;
  final VoidCallback onPlayToggle;
  final bool compactFullscreenButton;
  final bool pulseCenter;

  const ChamberCenterPortalDial({
    super.key,
    required this.controller,
    required this.size,
    required this.dialKey,
    required this.onPlayToggle,
    this.compactFullscreenButton = false,
    this.pulseCenter = true,
  });

  @override
  State<ChamberCenterPortalDial> createState() =>
      _ChamberCenterPortalDialState();
}

class _ChamberCenterPortalDialState extends State<ChamberCenterPortalDial> {
  double _elapsedAccum = 0.0;
  double _lastClockVal = 0.0;
  double _smoothVoiceRms = 0.0;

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
    final controller = widget.controller;
    final size = widget.size;
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';

    return Obx(() {
      final mode = readCenterVisualMode(controller);
      final customSymbol = readUseCustomCenterSymbol(controller);
      final preset = readCenterPortalPreset(controller);
      final isLiving = mode != null;
      final primary = Color(preset.primaryColorValue);
      final secondary = Color(preset.secondaryColorValue);
      final glow = Color(preset.glowColorValue);

      final posX = controller.posX.value;
      final posY = controller.posY.value;
      final posZ = controller.posZ.value;
      final scale = (size / 350.0).clamp(0.75, 1.35);

      CustomSliderColors themedRingColors(
        CustomSliderColors cybernetic,
        Color ringAccent,
      ) {
        if (!isLiving && !customSymbol) return cybernetic;
        return CustomSliderColors(
          dotColor: Colors.white.withValues(alpha: 0.92),
          trackColor: ringAccent.withValues(alpha: 0.22),
          progressBarColors: [
            ringAccent.withValues(alpha: 0.85),
            glow.withValues(alpha: 0.65),
          ],
          shadowColor: ringAccent.withValues(alpha: 0.35),
          shadowMaxOpacity: 0.28,
        );
      }

      CircularSliderAppearance ring(
        double fraction,
        double start,
        double range,
        CustomSliderWidths baseWidths,
        CustomSliderColors colors,
      ) => CircularSliderAppearance(
        size: size * fraction,
        startAngle: start,
        angleRange: range,
        customWidths: CustomSliderWidths(
          trackWidth: (baseWidths.trackWidth ?? 2) * scale,
          progressBarWidth:
              (baseWidths.progressBarWidth ?? 10) * scale * (isLiving ? 0.72 : 1.0),
          shadowWidth: (baseWidths.shadowWidth ?? 12) * scale,
        ),
        customColors: colors,
        animationEnabled: false,
      );

      final activeLabel = mode != null
          ? mode.label(locale)
          : (isEs ? 'ॐ Cibernético' : 'ॐ Cybernetic');

      return SizedBox(
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // ── Centerpiece Circular Dial + Embedded Live Visual Portal ──
            SizedBox.square(
              key: widget.dialKey,
              dimension: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                    // Layer 0: Live animated visual clipped cleanly inside the circular dial
                    if (isLiving)
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.all(size * 0.042),
                          child: IgnorePointer(
                            child: ClipOval(
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF060812),
                                  border: Border.all(
                                    color: glow.withValues(alpha: 0.35),
                                    width: 1.2,
                                  ),
                                ),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 520),
                                  child: KeyedSubtree(
                                    key: ValueKey('dial-visual-${mode.name}'),
                                    child: _buildLiveVisualLayer(
                                      context: context,
                                      mode: mode,
                                      preset: preset,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                  // Layer 1: 4 Concentric Interactive Circular Sliders (Freq + 3D X/Y/Z)
                  SleekCircularSlider(
                    appearance: ring(
                      1.0,
                      180,
                      360,
                      NeomSliderConstants.customWidth01,
                      themedRingColors(
                        NeomSliderConstants.customColors01,
                        glow,
                      ),
                    ),
                    min: NeomGeneratorConstants.frequencyMin,
                    max: controller.isAdmin
                        ? NeomGeneratorConstants.frequencyMax
                        : NeomGeneratorConstants.frequencyLimit,
                    initialValue: controller.currentFreq.value.clamp(
                      NeomGeneratorConstants.frequencyMin,
                      controller.isAdmin
                          ? NeomGeneratorConstants.frequencyMax
                          : NeomGeneratorConstants.frequencyLimit,
                    ),
                    onChange: (double val) async =>
                        await controller.setFrequency(val),
                    innerWidget: (double value) {
                      return Align(
                        alignment: Alignment.center,
                        child: SleekCircularSlider(
                          appearance: ring(
                            0.83,
                            360,
                            180,
                            NeomSliderConstants.customWidth02,
                            themedRingColors(
                              NeomSliderConstants.customColors02,
                              primary,
                            ),
                          ),
                          min: NeomGeneratorConstants.positionMin,
                          max: NeomGeneratorConstants.positionMax,
                          initialValue: -posX,
                          onChange: (double val) {
                            controller.setParameterPosition(
                              x: -val,
                              y: controller.posY.value,
                              z: controller.posZ.value,
                            );
                          },
                          innerWidget: (double v) {
                            return Align(
                              alignment: Alignment.center,
                              child: SleekCircularSlider(
                                appearance: ring(
                                  0.62,
                                  90,
                                  270,
                                  NeomSliderConstants.customWidth03,
                                  themedRingColors(
                                    NeomSliderConstants.customColors03,
                                    secondary,
                                  ),
                                ),
                                min: NeomGeneratorConstants.positionMin,
                                max: NeomGeneratorConstants.positionMax,
                                initialValue: posY,
                                onChange: (double val) {
                                  controller.setParameterPosition(
                                    x: controller.posX.value,
                                    y: val,
                                    z: controller.posZ.value,
                                  );
                                },
                                innerWidget: (double v) {
                                  return Align(
                                    alignment: Alignment.center,
                                    child: SleekCircularSlider(
                                      appearance: ring(
                                        0.43,
                                        270,
                                        270,
                                        NeomSliderConstants.customWidth04,
                                        themedRingColors(
                                          NeomSliderConstants.customColors04,
                                          glow,
                                        ),
                                      ),
                                      min: NeomGeneratorConstants.positionMin,
                                      max: NeomGeneratorConstants.positionMax,
                                      initialValue: posZ,
                                      onChange: (double val) {
                                        controller.setParameterPosition(
                                          x: controller.posX.value,
                                          y: controller.posY.value,
                                          z: val,
                                        );
                                      },
                                      innerWidget: (_) =>
                                          const SizedBox.shrink(),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),

                  // Layer 2: Center Symbol Play/Stop Orb (prominent glowing OM in Cybernetic
                  // or any chosen sacred glyph + chakra colors scaled generously inside the portal)
                  _CenterSymbolButton(
                    controller: controller,
                    iconSize: (size * 0.23).clamp(54.0, 118.0),
                    pulseEnabled: widget.pulseCenter,
                    symbolGlyph: customSymbol ? preset.centerGlyph : null,
                    accentColor: (isLiving || customSymbol) ? glow : null,
                    secondaryColor: (isLiving || customSymbol) ? primary : null,
                    translucentBackdrop: isLiving,
                    onPressed: widget.onPlayToggle,
                  ),
                ],
              ),
            ),

            // Top-left active template indicator pill (tap to cycle templates)
            Positioned(
              top: 4,
              left: 4,
              child: Tooltip(
                message: isEs
                    ? 'Cambiar escena visual del centro'
                    : 'Switch center visual scene',
                child: InkWell(
                  key: const ValueKey('chamber-dial-template-badge'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => cycleCenterPortalSafe(controller, 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (isLiving ? glow : AppColor.bondiBlue)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (isLiving ? glow : AppColor.bondiBlue)
                            .withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (mode != null && customSymbol) ...[
                          NeomSacredGlyph(
                            glyph: preset.centerGlyph,
                            size: 13.5,
                            color: glow,
                            glowColor: glow,
                          ),
                          const SizedBox(width: 5),
                        ] else ...[
                          Icon(
                            mode?.icon ?? Icons.hub_rounded,
                            size: 12.5,
                            color: isLiving ? glow : AppColor.bondiBlue,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          activeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Top-right Fullscreen Living Experience expand button
            Positioned(
              top: 4,
              right: 4,
              child: ChamberDialFullscreenButton(
                controller: controller,
                compact: widget.compactFullscreenButton,
              ),
            ),

            // Left / Right subtle carousel arrows to move between visual templates directly on the dial
            Positioned(
              left: 2,
              child: _cycleArrowButton(
                key: const ValueKey('chamber-dial-prev-visual'),
                icon: Icons.chevron_left_rounded,
                tooltip: isEs ? 'Escena anterior' : 'Previous scene',
                accent: isLiving ? glow : AppColor.bondiBlue,
                onTap: () => cycleCenterPortalSafe(controller, -1),
              ),
            ),
            Positioned(
              right: 2,
              child: _cycleArrowButton(
                key: const ValueKey('chamber-dial-next-visual'),
                icon: Icons.chevron_right_rounded,
                tooltip: isEs ? 'Siguiente escena' : 'Next scene',
                accent: isLiving ? glow : AppColor.bondiBlue,
                onTap: () => cycleCenterPortalSafe(controller, 1),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _cycleArrowButton({
    required Key key,
    required IconData icon,
    required String tooltip,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.42),
        shape: CircleBorder(
          side: BorderSide(color: accent.withValues(alpha: 0.35)),
        ),
        child: InkWell(
          key: key,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 20, color: Colors.white70),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveVisualLayer({
    required BuildContext context,
    required NeomAmbientVisualMode mode,
    required NeomSoundscapePreset preset,
  }) {
    final controller = widget.controller;
    return VisualAnimation(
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
            final t = _elapsedAccum;
            final beatPhase = t * max(0.5, beat) * 2 * pi;

            double rawVoice = 0.0;
            bool userOmming = false;
            double sensitivity = 1.15;
            try {
              final tracking = controller.isTrackingOmming.value;
              final snap = controller.propiarmoniaSnapshot.value;
              sensitivity = controller.voiceVisualSensitivity.value;
              if (tracking) {
                rawVoice = max(
                  snap.liveRms,
                  controller.propiarmoniaTracker.analyzer.liveRms,
                );
                userOmming =
                    snap.isOmmingNow ||
                    controller.propiarmoniaTracker.analyzer.isOmmingNow;
              }
            } catch (_) {}
            final targetVoice = (rawVoice * sensitivity).clamp(0.0, 1.0);
            _smoothVoiceRms = targetVoice > _smoothVoiceRms
                ? _smoothVoiceRms * 0.55 + targetVoice * 0.45
                : _smoothVoiceRms * 0.88 + targetVoice * 0.12;
            final reactiveOmming =
                ((playing ? 0.52 : 0.24) + _smoothVoiceRms * 0.48)
                    .clamp(0.0, 1.0);

            final visualState = NeomAmbientVisualState(
              mode: mode,
              preset: preset,
              carrierHz: hz,
              binauralBeatHz: beat,
              timeSeconds: t,
              isPlaying: playing,
              ommingLevel: reactiveOmming,
              userVoiceRms: _smoothVoiceRms,
              isUserOmming: userOmming,
              beatPhase: beatPhase,
              breathValue: 0.5 + 0.5 * sin(t * 0.7),
              spatialMode: _safeSpatialMode(),
              spatialIntensity: _safeSpatialIntensity(),
              orbitPhase: t * 0.55,
            );

            final resolved = NeomSoundscapeVisualRegistry.build(
              context,
              visualState,
              simplified: true,
            );

            if (resolved != null) {
              return RepaintBoundary(child: resolved);
            }

            return RepaintBoundary(
              child: CustomPaint(
                painter: NeomMandalaVortexPainter(
                  timeSeconds: t,
                  primaryColor: visualState.primaryColor,
                  secondaryColor: visualState.secondaryColor,
                  glowColor: visualState.glowColor,
                  petalCount: preset.petalCount,
                  style: preset.visualStyle,
                  centerGlyph: '',
                  ommingLevel: reactiveOmming,
                  beatPhase: beatPhase,
                  simplified: true,
                ),
                size: Size.infinite,
              ),
            );
          });
        },
      ),
    );
  }
}

class _CenterSymbolButton extends StatelessWidget {
  final NeomGeneratorController controller;
  final double iconSize;
  final bool pulseEnabled;
  final String? symbolGlyph;
  final Color? accentColor;
  final Color? secondaryColor;
  final bool translucentBackdrop;
  final VoidCallback onPressed;

  const _CenterSymbolButton({
    required this.controller,
    required this.iconSize,
    required this.pulseEnabled,
    required this.onPressed,
    this.symbolGlyph,
    this.accentColor,
    this.secondaryColor,
    this.translucentBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final playing = controller.isPlaying.value;
      final requested = controller.playbackRequested.value;
      final transitioning = controller.isPlaybackTransitioning.value;

      if (!pulseEnabled) {
        return ChamberPlaybackButton(
          requested: requested,
          transitioning: transitioning,
          iconSize: iconSize,
          symbolGlyph: symbolGlyph,
          accentColor: accentColor,
          secondaryColor: secondaryColor,
          translucentBackdrop: translucentBackdrop,
          onPressed: onPressed,
        );
      }

      final beat = controller.currentBeat.value.clamp(0.5, 50.0);
      final halfCycleMs = (1000 / beat).round().clamp(100, 2000);
      return VisualAnimation(
        active: playing,
        respectReducedMotion: false,
        duration: Duration(milliseconds: halfCycleMs * 2),
        builder: (_, clock, _) => AnimatedBuilder(
          animation: clock,
          builder: (_, _) {
            final pulse = playing ? 1 - (2 * clock.value - 1).abs() : 0.0;
            return ChamberPlaybackButton(
              requested: requested,
              transitioning: transitioning,
              iconSize: iconSize,
              pulse: pulse,
              symbolGlyph: symbolGlyph,
              accentColor: accentColor,
              secondaryColor: secondaryColor,
              translucentBackdrop: translucentBackdrop,
              onPressed: onPressed,
            );
          },
        ),
      );
    });
  }
}
