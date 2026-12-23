import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/utils/constants/translations/app_translation_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../utils/constants/generator_translation_constants.dart';
import '../../utils/constants/neom_generator_constants.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_mandala_vortex_painter.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import '../stage/neom_stage_control_sheet.dart';
import 'chamber_center_portal.dart';
import 'chamber_controls.dart';
import 'chamber_post_session_invite_dialog.dart';
import 'neom_burning_incense_widget.dart';
import 'neom_sacred_glyph.dart';
import 'visual_animation.dart';

/// Safe helpers for controller test fakes that implement [NeomGeneratorController]
/// via `noSuchMethod` without cinema or ambient sound layer observables.
bool readCinemaMode(NeomGeneratorController controller) {
  try {
    return controller.cinemaMode.value;
  } catch (_) {
    // Keep enclosing Obx subscribed cleanly on lightweight test fakes.
    controller.isPlaying.value;
    return false;
  }
}

void setCinemaModeSafe(NeomGeneratorController controller, bool enabled) {
  try {
    controller.setCinemaMode(enabled);
  } catch (_) {}
}

/// Soft full-canvas ambient cinema projection rendered behind Cámara Neom's
/// studio columns whenever a living visual scene is active, turning the entire
/// screen into an atmospheric meditation cinema without obscuring controls.
class ChamberCinemaBackdrop extends StatefulWidget {
  final NeomGeneratorController controller;
  final double opacity;

  const ChamberCinemaBackdrop({
    super.key,
    required this.controller,
    this.opacity = 0.24,
  });

  @override
  State<ChamberCinemaBackdrop> createState() => _ChamberCinemaBackdropState();
}

class _ChamberCinemaBackdropState extends State<ChamberCinemaBackdrop> {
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
    return Obx(() {
      final mode = readCenterVisualMode(controller);
      if (mode == null) return const SizedBox.shrink();
      final preset = readCenterPortalPreset(controller);

      return IgnorePointer(
        child: Opacity(
          key: const ValueKey('chamber-ambient-cinema-backdrop'),
          opacity: widget.opacity,
          child: VisualAnimation(
            active: true,
            respectReducedMotion: false,
            duration: const Duration(seconds: 16),
            builder: (context, clock, _) => AnimatedBuilder(
              animation: clock,
              builder: (context, _) {
                final delta = clock.value >= _lastClockVal
                    ? (clock.value - _lastClockVal)
                    : (1.0 - _lastClockVal + clock.value);
                _lastClockVal = clock.value;
                _elapsedAccum += delta * 16.0;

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
                      ((playing ? 0.50 : 0.22) + _smoothVoiceRms * 0.50)
                          .clamp(0.0, 1.0);

                  final state = NeomAmbientVisualState(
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
                    breathValue: 0.5 + 0.5 * sin(t * 0.65),
                    spatialMode: _safeSpatialMode(),
                    spatialIntensity: _safeSpatialIntensity(),
                    orbitPhase: t * 0.45,
                  );

                  final resolved = NeomSoundscapeVisualRegistry.build(
                    context,
                    state,
                    simplified: true,
                  );

                  final visualChild = resolved != null
                      ? RepaintBoundary(child: resolved)
                      : RepaintBoundary(
                          child: CustomPaint(
                            painter: NeomMandalaVortexPainter(
                              timeSeconds: t,
                              primaryColor: state.primaryColor,
                              secondaryColor: state.secondaryColor,
                              glowColor: state.glowColor,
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

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    child: KeyedSubtree(
                      key: ValueKey('backdrop-${mode.name}'),
                      child: visualChild,
                    ),
                  );
                });
              },
            ),
          ),
        ),
      );
    });
  }
}

/// Pure, zero-scientific Fullscreen Meditation Cinema mode inside Cámara Neom.
///
/// Strips away every electronic/scientific element (AppBar, Oscilloscope,
/// Lissajous, Circuit/Perimeter waves, concentric sliders, Hz/Beat numbers,
/// modulation/coherence readouts) and fills the entire viewport with the living
/// visual scene, floating glowing sacred symbol, and whisper-quiet auto-fading
/// organic controls.
class ChamberCinemaView extends StatefulWidget {
  final NeomGeneratorController controller;

  const ChamberCinemaView({super.key, required this.controller});

  @override
  State<ChamberCinemaView> createState() => _ChamberCinemaViewState();
}

class _ChamberCinemaViewState extends State<ChamberCinemaView> {
  final FocusNode _focusNode = FocusNode();
  double _elapsedAccum = 0.0;
  double _lastClockVal = 0.0;
  double _orbitYaw = 0.0;
  double _orbitPitch = 0.0;
  bool _hudVisible = true;
  bool _showCenterSymbol = true;
  bool _mixerOpen = false;
  Timer? _hideHudTimer;
  final List<_ImmersionRipple> _ripples = [];
  double _lastRippleSpawnTime = -10.0;
  double _lastVoiceRippleTime = -10.0;
  double _smoothVoiceRms = 0.0;

  void _spawnRipple(Offset pos, Color color, {bool throttle = false}) {
    if (throttle && (_elapsedAccum - _lastRippleSpawnTime) < 0.16) return;
    _lastRippleSpawnTime = _elapsedAccum;
    _ripples.removeWhere((r) => (_elapsedAccum - r.birthTime) > 2.0);
    if (_ripples.length >= 10) _ripples.removeAt(0);
    _ripples.add(
      _ImmersionRipple(
        origin: pos,
        birthTime: _elapsedAccum,
        color: color,
      ),
    );
  }

  void _stepScene(int delta) {
    _wakeHud();
    final modes = NeomAmbientVisualMode.values;
    final current = _resolveCinemaVisualMode();
    final idx = modes.indexOf(current);
    final nextIdx = ((idx < 0 ? 0 : idx) + delta) % modes.length;
    final nextMode = modes[nextIdx < 0 ? nextIdx + modes.length : nextIdx];
    _safeCall(() => widget.controller.setCenterVisualMode(nextMode));
  }

  @override
  void initState() {
    super.initState();
    _scheduleHudFade();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _hideHudTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _wakeHud() {
    if (!_hudVisible && mounted) {
      setState(() => _hudVisible = true);
    }
    _scheduleHudFade();
  }

  void _toggleHud() {
    setState(() => _hudVisible = !_hudVisible);
    if (_hudVisible) {
      _scheduleHudFade();
    } else {
      _hideHudTimer?.cancel();
    }
  }

  void _scheduleHudFade() {
    _hideHudTimer?.cancel();
    if (_mixerOpen ||
        !widget.controller.isPlaying.value ||
        _readBool(() => widget.controller.isRecording.value)) {
      return;
    }
    _hideHudTimer = Timer(const Duration(milliseconds: 4800), () {
      if (mounted &&
          !_mixerOpen &&
          widget.controller.isPlaying.value &&
          !_readBool(() => widget.controller.isRecording.value)) {
        setState(() => _hudVisible = false);
      }
    });
  }

  void _toggleMixer() {
    setState(() {
      _mixerOpen = !_mixerOpen;
      if (_mixerOpen) _hudVisible = true;
    });
    if (_mixerOpen) {
      _hideHudTimer?.cancel();
    } else {
      _scheduleHudFade();
    }
  }

  void _exitCinema() {
    _hideHudTimer?.cancel();
    setCinemaModeSafe(widget.controller, false);
  }

  NeomAmbientVisualMode _resolveCinemaVisualMode() {
    final current = readCenterVisualMode(widget.controller);
    if (current != null) return current;
    try {
      final preferred = widget.controller.preferredLivingVisualMode.value;
      if (NeomSoundscapeVisualRegistry.supports(preferred)) return preferred;
    } catch (_) {}
    if (NeomSoundscapeVisualRegistry.supports(NeomAmbientVisualMode.spatial3d)) {
      return NeomAmbientVisualMode.spatial3d;
    }
    return NeomAmbientVisualMode.mandala;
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

  bool _readBool(bool Function() reader) {
    try {
      return reader();
    } catch (_) {
      return false;
    }
  }

  void _safeCall(VoidCallback fn) {
    try {
      fn();
    } catch (_) {}
  }

  Future<void> _handlePlayToggle() async {
    _wakeHud();
    final controller = widget.controller;
    final wasPlaying = controller.isPlaying.value;
    final elapsed = controller.sessionElapsed;
    await controller.playStopPreview();
    if (!mounted) return;
    if (controller.isPlaying.value) {
      _scheduleHudFade();
    } else {
      _hideHudTimer?.cancel();
      if (!_hudVisible) setState(() => _hudVisible = true);
      if (wasPlaying && !controller.playbackRequested.value) {
        await ChamberPostSessionInviteDialog.showIfEligible(
          context,
          controller,
          elapsed: elapsed,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';

    final cinemaModes = NeomAmbientVisualMode.values;

    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.escape) {
          _exitCinema();
        } else if (key == LogicalKeyboardKey.arrowRight) {
          _stepScene(1);
        } else if (key == LogicalKeyboardKey.arrowLeft) {
          _stepScene(-1);
        } else if (key == LogicalKeyboardKey.space) {
          unawaited(_handlePlayToggle());
        } else if (key == LogicalKeyboardKey.keyO) {
          _wakeHud();
          setState(() => _showCenterSymbol = !_showCenterSymbol);
        }
      },
      child: MouseRegion(
        onHover: (_) => _wakeHud(),
        child: Scaffold(
          key: const ValueKey('chamber-cinema-view'),
          backgroundColor: const Color(0xFF03040A),
          body: Obx(() {
            final mode = _resolveCinemaVisualMode();
            final customSymbol = readUseCustomCenterSymbol(controller);
            final preset = readCenterPortalPreset(controller);
            final primary = Color(preset.primaryColorValue);
            final secondary = Color(preset.secondaryColorValue);
            final glow = Color(preset.glowColorValue);
            final playing = controller.isPlaying.value;
            final requested = controller.playbackRequested.value;
            final beat = controller.currentBeat.value.clamp(0.5, 50.0);
            final omOn = _readBool(() => controller.ambientOmmingEnabled.value);
            final airOn = _readBool(() => controller.ambientAirEnabled.value);
            final instOn = _readBool(
              () => controller.ambientInstrumentEnabled.value,
            );
            final harmOn = _readBool(
              () => controller.ambientHarmonicEnabled.value,
            );
            final pulseOn = _readBool(
              () => controller.ambientPulseEnabled.value,
            );
            final spkOn = _readBool(
              () => controller.ambientSparkleEnabled.value,
            );
            final autoJourney = _readBool(
              () => controller.autoJourneyEnabled.value,
            );
            final recording = _readBool(() => controller.isRecording.value);
            final liveMicOn = _readBool(() => controller.isTrackingOmming.value);
            final detectedHz = _readDouble(
              () => controller.detectedFrequency.value,
              0.0,
            );
            final voiceSensitivity = _readDouble(
              () => controller.voiceVisualSensitivity.value,
              1.15,
            );
            double vocalHz = 0.0;
            bool userOmming = false;
            double vocalHarmony = 0.0;
            double snapVoiceRms = 0.0;
            try {
              final snap = controller.propiarmoniaSnapshot.value;
              snapVoiceRms = snap.liveRms;
              vocalHz = snap.detectedVocalHz;
              userOmming = snap.isOmmingNow;
              vocalHarmony = snap.harmonicResonance;
            } catch (_) {}

            final activeLayerCount = [
              omOn,
              airOn,
              instOn,
              harmOn,
              pulseOn,
              spkOn,
            ].where((e) => e).length;

            final rootHz = controller.currentFreq.value;
            final beatHz = controller.currentBeat.value;
            final effectiveHudVisible = _hudVisible || recording || _mixerOpen;
            final viewSize = MediaQuery.sizeOf(context);
            final isNarrow = viewSize.width < 700;

            return Stack(
              fit: StackFit.expand,
              children: [
                // ── 1. Edge-to-Edge Living Visual Projection + Interactive Ripples ──
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    _spawnRipple(
                      details.localPosition,
                      customSymbol ? glow : mode.accentColor,
                    );
                    if (_mixerOpen) {
                      _toggleMixer();
                    } else {
                      _toggleHud();
                    }
                  },
                  onPanUpdate: (details) {
                    _spawnRipple(
                      details.localPosition,
                      customSymbol ? glow : mode.accentColor,
                      throttle: true,
                    );
                    setState(() {
                      _orbitYaw += details.delta.dx * 0.0085;
                      _orbitPitch =
                          (_orbitPitch + details.delta.dy * 0.0045)
                              .clamp(-0.65, 0.65);
                    });
                  },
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

                        final t = _elapsedAccum;
                        final beatPhase = t * beat * 2 * pi;

                        double instantVoice = snapVoiceRms;
                        bool instantOmming = userOmming;
                        if (liveMicOn) {
                          try {
                            final analyzer =
                                controller.propiarmoniaTracker.analyzer;
                            instantVoice = max(instantVoice, analyzer.liveRms);
                            instantOmming =
                                instantOmming || analyzer.isOmmingNow;
                          } catch (_) {}
                        } else {
                          instantVoice = 0.0;
                          instantOmming = false;
                        }

                        final targetVoice =
                            (instantVoice * voiceSensitivity).clamp(0.0, 1.0);
                        _smoothVoiceRms = targetVoice > _smoothVoiceRms
                            ? _smoothVoiceRms * 0.48 + targetVoice * 0.52
                            : _smoothVoiceRms * 0.86 + targetVoice * 0.14;

                        // Emit concentric vocal light ripples from center when
                        // the practitioner speaks, hums, or chants OM live.
                        if (liveMicOn &&
                            _smoothVoiceRms > 0.14 &&
                            (t - _lastVoiceRippleTime) >
                                (instantOmming ? 0.34 : 0.52)) {
                          _lastVoiceRippleTime = t;
                          _spawnRipple(
                            Offset(viewSize.width * 0.5, viewSize.height * 0.5),
                            instantOmming
                                ? const Color(0xFF69F0AE)
                                : (customSymbol ? glow : mode.accentColor),
                          );
                        }

                        final reactiveOmming =
                            ((playing ? 0.56 : 0.28) + _smoothVoiceRms * 0.52)
                                .clamp(0.0, 1.0);

                        final visualState = NeomAmbientVisualState(
                          mode: mode,
                          preset: preset,
                          carrierHz: controller.currentFreq.value,
                          binauralBeatHz: controller.currentBeat.value,
                          timeSeconds: t,
                          isPlaying: playing,
                          ommingLevel: reactiveOmming,
                          userVoiceRms: _smoothVoiceRms,
                          isUserOmming: instantOmming,
                          beatPhase: beatPhase,
                          breathValue: 0.5 + 0.5 * sin(t * 0.7),
                          spatialMode: _safeSpatialMode(),
                          spatialIntensity: _safeSpatialIntensity(),
                          orbitPhase: t * 0.55,
                          userOrbitYaw: _orbitYaw,
                          userOrbitPitch: _orbitPitch,
                        );

                        final resolved = NeomSoundscapeVisualRegistry.build(
                          context,
                          visualState,
                        );

                        final sceneLayer = resolved != null
                            ? RepaintBoundary(child: resolved)
                            : RepaintBoundary(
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
                                  ),
                                  size: Size.infinite,
                                ),
                              );

                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 550),
                              child: KeyedSubtree(
                                key: ValueKey('cinema-live-${mode.name}'),
                                child: sceneLayer,
                              ),
                            ),
                            if (_ripples.isNotEmpty)
                              IgnorePointer(
                                child: CustomPaint(
                                  painter: _ImmersionRipplePainter(
                                    ripples: _ripples,
                                    now: t,
                                  ),
                                  size: Size.infinite,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // ── 2. Soft Theater Vignette ──
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 1.05,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.14),
                          Colors.black.withValues(alpha: 0.58),
                        ],
                        stops: const [0.45, 0.78, 1.0],
                      ),
                    ),
                  ),
                ),

                // ── 3. Floating Luminous Sacred Symbol (Tap to Play / Pause) ──
                if (_showCenterSymbol)
                  Center(
                    child: VisualAnimation(
                      active: playing || liveMicOn,
                      respectReducedMotion: false,
                      duration: Duration(
                        milliseconds:
                            ((1000 / beat).round().clamp(140, 2000)) * 2,
                      ),
                      builder: (_, clock, _) => AnimatedBuilder(
                        animation: clock,
                        builder: (_, _) {
                          final pulse =
                              playing ? 1 - (2 * clock.value - 1).abs() : 0.0;
                          final voiceBoost = liveMicOn ? _smoothVoiceRms : 0.0;
                          final baseAccent =
                              customSymbol ? glow : AppColor.bondiBlue;
                          final accent = userOmming
                              ? Color.lerp(
                                  baseAccent,
                                  const Color(0xFF69F0AE),
                                  0.68,
                                )!
                              : Color.lerp(
                                  baseAccent,
                                  const Color(0xFF64FFDA),
                                  voiceBoost * 0.45,
                                )!;
                          final orbSize =
                              132.0 + pulse * 10.0 + voiceBoost * 42.0;
                          final glowing = requested || voiceBoost > 0.06;
                          return Semantics(
                            button: true,
                            label: requested
                                ? (isEs ? 'Pausar sesión' : 'Pause session')
                                : (isEs ? 'Iniciar sesión' : 'Start session'),
                            child: GestureDetector(
                              key: const ValueKey('chamber-cinema-center-symbol'),
                              onTap: _handlePlayToggle,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: orbSize,
                                height: orbSize,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      accent.withValues(
                                        alpha: glowing
                                            ? (0.32 +
                                                  pulse * 0.20 +
                                                  voiceBoost * 0.34)
                                                .clamp(0.0, 0.92)
                                            : 0.14,
                                      ),
                                      primary.withValues(
                                        alpha: glowing ? 0.26 : 0.10,
                                      ),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.62, 1.0],
                                  ),
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: glowing
                                          ? (0.60 +
                                                pulse * 0.28 +
                                                voiceBoost * 0.30)
                                              .clamp(0.0, 1.0)
                                          : 0.30,
                                    ),
                                    width: glowing ? (1.8 + voiceBoost * 1.4) : 1.0,
                                  ),
                                  boxShadow: glowing
                                      ? [
                                          BoxShadow(
                                            color: accent.withValues(
                                              alpha: (0.30 +
                                                      pulse * 0.24 +
                                                      voiceBoost * 0.42)
                                                  .clamp(0.0, 0.92),
                                            ),
                                            blurRadius:
                                                28 + pulse * 20 + voiceBoost * 44,
                                            spreadRadius:
                                                4 + pulse * 5 + voiceBoost * 16,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: customSymbol
                                    ? NeomSacredGlyph(
                                        glyph: preset.centerGlyph,
                                        size: preset.centerGlyph.length > 2
                                            ? 60
                                            : 68,
                                        color: Colors.white.withValues(
                                          alpha: requested ? 0.96 : 0.78,
                                        ),
                                        glowColor: accent,
                                        shadows: [
                                          Shadow(
                                            color: accent.withValues(
                                              alpha: 0.85,
                                            ),
                                            blurRadius: 18 + pulse * 14,
                                          ),
                                        ],
                                      )
                                    : FaIcon(
                                        FontAwesomeIcons.om,
                                        size: 62,
                                        color: Color.lerp(
                                          accent,
                                          Colors.white,
                                          requested ? (0.35 + pulse * 0.4) : 0.4,
                                        ),
                                        shadows: [
                                          Shadow(
                                            color: accent.withValues(
                                              alpha: 0.85,
                                            ),
                                            blurRadius: 18 + pulse * 14,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                // ── 3b. Subtle Vertical Burning Incense Stick (Right Margin) ──
                Positioned(
                  right: 14,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: IgnorePointer(
                      child: NeomBurningIncenseWidget(
                        controller: controller,
                        axis: Axis.vertical,
                        showWhenFreePlaying: true,
                      ),
                    ),
                  ),
                ),

                // ── 4. Minimal Top Bar: Mixer (left) · Voz / Viaje / ॐ / Salir (right) ──
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 350),
                    opacity: effectiveHudVisible ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !effectiveHudVisible,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                          child: Row(
                            children: [
                              // Left: Sound & Voice Mixer toggle + Multi-Screen Stage launcher
                              _cinemaPill(
                                key: const ValueKey(
                                  'chamber-cinema-mixer-toggle',
                                ),
                                icon: Icons.tune_rounded,
                                label: isNarrow
                                    ? (activeLayerCount > 0
                                          ? '$activeLayerCount'
                                          : '')
                                    : (activeLayerCount > 0
                                          ? 'Mixer · $activeLayerCount'
                                          : 'Mixer'),
                                accent: const Color(0xFF64FFDA),
                                active: _mixerOpen || activeLayerCount > 0,
                                onTap: _toggleMixer,
                              ),
                              const SizedBox(width: 6),
                              _cinemaPill(
                                key: const ValueKey(
                                  'chamber-cinema-stage-toggle',
                                ),
                                icon: Icons.connected_tv_rounded,
                                label: isNarrow
                                    ? ''
                                    : (isEs ? 'Pantallas' : 'Stage'),
                                accent: const Color(0xFF38BDF8),
                                active: false,
                                onTap: () {
                                  _wakeHud();
                                  unawaited(
                                    showNeomStageControlSheet(
                                      context,
                                      controller,
                                    ),
                                  );
                                },
                              ),
                              const Spacer(),
                              // Right: Continuous Meditation Mic · Viaje · ॐ · Salir (far right)
                              _cinemaPill(
                                key: const ValueKey('chamber-cinema-live-mic'),
                                icon: liveMicOn
                                    ? Icons.graphic_eq_rounded
                                    : Icons.mic_none_rounded,
                                label: isNarrow
                                    ? ''
                                    : (liveMicOn
                                          ? (vocalHz > 40
                                                ? 'ॐ ${vocalHz.round()} Hz'
                                                : (isEs
                                                      ? 'Voz ON'
                                                      : 'Voice ON'))
                                          : (isEs ? 'Voz' : 'Voice')),
                                accent: liveMicOn
                                    ? const Color(0xFF00E676)
                                    : const Color(0xFF80CBC4),
                                active: liveMicOn,
                                onTap: () {
                                  _wakeHud();
                                  _safeCall(controller.toggleOmmingPractice);
                                },
                              ),
                              const SizedBox(width: 6),
                              _cinemaPill(
                                key: const ValueKey(
                                  'chamber-cinema-auto-journey',
                                ),
                                icon: Icons.all_inclusive_rounded,
                                label: isNarrow
                                    ? ''
                                    : (isEs ? 'Viaje' : 'Auto'),
                                accent: const Color(0xFF64FFDA),
                                active: autoJourney,
                                onTap: () {
                                  _wakeHud();
                                  _safeCall(controller.toggleAutoJourney);
                                },
                              ),
                              const SizedBox(width: 6),
                              _omSymbolToggleBtn(
                                key: const ValueKey(
                                  'chamber-cinema-toggle-symbol',
                                ),
                                visible: _showCenterSymbol,
                                accent: customSymbol ? glow : AppColor.bondiBlue,
                                tooltip: _showCenterSymbol
                                    ? (isEs
                                          ? 'Ocultar símbolo central'
                                          : 'Hide center symbol')
                                    : (isEs
                                          ? 'Mostrar símbolo central'
                                          : 'Show center symbol'),
                                onTap: () {
                                  _wakeHud();
                                  setState(
                                    () => _showCenterSymbol = !_showCenterSymbol,
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              _cinemaPill(
                                key: const ValueKey('chamber-cinema-exit'),
                                icon: Icons.fullscreen_exit_rounded,
                                label: isNarrow
                                    ? ''
                                    : (isEs ? 'Salir' : 'Exit'),
                                accent: Colors.white70,
                                active: false,
                                onTap: _exitCinema,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // ── 4b. Whisper-Quiet Live Meditation Voice Indicator (stays visible when mic is ON) ──
                if (liveMicOn && !_mixerOpen)
                  Positioned(
                    top: effectiveHudVisible ? 60 : 18,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: AnimatedContainer(
                          key: const ValueKey('chamber-cinema-voice-live-badge'),
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.44),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: (userOmming
                                      ? const Color(0xFF00E676)
                                      : const Color(0xFF64FFDA))
                                  .withValues(
                                    alpha: userOmming ? 0.85 : 0.42,
                                  ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                userOmming
                                    ? Icons.graphic_eq_rounded
                                    : Icons.mic_rounded,
                                size: 13,
                                color: userOmming
                                    ? const Color(0xFF69F0AE)
                                    : const Color(0xFF64FFDA),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                userOmming && vocalHz > 40
                                    ? (isEs
                                          ? 'ॐ Voz resonando · ${vocalHz.round()} Hz · ${(vocalHarmony * 100).round()}% armonía'
                                          : 'ॐ Voice resonating · ${vocalHz.round()} Hz · ${(vocalHarmony * 100).round()}% harmony')
                                    : (isEs
                                          ? 'Micrófono vivo · canta OM o respira para modular'
                                          : 'Live meditation mic · chant OM or breathe to modulate'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // ── 4c. Floating Translucent Live Sound & Voice Mixer ──
                if (_mixerOpen)
                  Positioned(
                    top: 64,
                    left: 14,
                    child: SafeArea(
                      top: false,
                      child: _buildImmersionMixerPanel(
                        context: context,
                        locale: locale,
                        isEs: isEs,
                        accent: customSymbol ? glow : const Color(0xFF64FFDA),
                        secondary: secondary,
                        liveMicOn: liveMicOn,
                        userOmming: userOmming,
                        vocalHz: vocalHz,
                        vocalHarmony: vocalHarmony,
                        voiceSensitivity: voiceSensitivity,
                        maxWidth: min(334.0, viewSize.width - 28),
                        maxHeight: (viewSize.height - 230).clamp(220.0, 460.0),
                      ),
                    ),
                  ),

                // ── 5. Pyramid Bottom Dock (Tuner → Symbols → Sound Layers + Play → Living Visual Scenes) ──
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 350),
                    opacity: effectiveHudVisible ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !effectiveHudVisible,
                      child: SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.76),
                              ],
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Tier 1 (Apex): Compact Translucent Frequency / Microphone / Binaural Tuner
                              _buildImmersionTunerBar(
                                context: context,
                                isEs: isEs,
                                rootHz: rootHz,
                                beatHz: beatHz,
                                recording: recording,
                                detectedHz: detectedHz,
                                accent: customSymbol ? glow : AppColor.bondiBlue,
                              ),
                              const SizedBox(height: 9),

                              // Tier 2: Symbol & Color Aura orbs (OM first by default!)
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _symbolOrb(
                                      key: const ValueKey('cinema-symbol-om'),
                                      glyph: 'ॐ',
                                      color: AppColor.bondiBlue,
                                      selected: !customSymbol,
                                      onTap: () {
                                        _wakeHud();
                                        _safeCall(controller.selectOmSymbol);
                                      },
                                    ),
                                    for (final p in NeomSoundscapeCatalog.all)
                                      _symbolOrb(
                                        key: ValueKey('cinema-symbol-${p.id}'),
                                        glyph: p.centerGlyph,
                                        color: Color(p.glowColorValue),
                                        selected:
                                            customSymbol && preset.id == p.id,
                                        onTap: () {
                                          _wakeHud();
                                          _safeCall(
                                            () => controller
                                                .selectCenterSymbolPreset(
                                                  p,
                                                  promoteToAnimatedIfCybernetic:
                                                      false,
                                                ),
                                          );
                                        },
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 9),

                              // Tier 3: 6 Gradual Sound Layers + Soft Play/Pause Orb
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 7,
                                runSpacing: 7,
                                children: [
                                  _cinemaPill(
                                    icon: Icons.record_voice_over_rounded,
                                    label: 'Omming',
                                    accent: const Color(0xFFBA68C8),
                                    active: omOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(controller.toggleAmbientOmming);
                                    },
                                  ),
                                  _cinemaPill(
                                    icon: Icons.air_rounded,
                                    label: isEs ? 'Ambiente' : 'Ambience',
                                    accent: Colors.cyanAccent,
                                    active: airOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(controller.toggleAmbientAir);
                                    },
                                  ),
                                  _cinemaPill(
                                    icon: Icons.music_note_rounded,
                                    label: isEs ? 'Instrumento' : 'Instrument',
                                    accent: secondary,
                                    active: instOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(
                                        controller.toggleAmbientInstrument,
                                      );
                                    },
                                  ),
                                  InkWell(
                                    key: const ValueKey(
                                      'chamber-cinema-play-toggle',
                                    ),
                                    customBorder: const CircleBorder(),
                                    onTap: _handlePlayToggle,
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (customSymbol
                                                ? glow
                                                : AppColor.bondiBlue)
                                            .withValues(
                                              alpha: playing ? 0.85 : 0.38,
                                            ),
                                        border: Border.all(
                                          color: Colors.white70,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: Icon(
                                        playing
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                    ),
                                  ),
                                  _cinemaPill(
                                    icon: Icons.graphic_eq_rounded,
                                    label: isEs ? 'Armónicos' : 'Harmonics',
                                    accent: const Color(0xFF64B5F6),
                                    active: harmOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(
                                        controller.toggleAmbientHarmonic,
                                      );
                                    },
                                  ),
                                  _cinemaPill(
                                    icon: Icons.favorite_border_rounded,
                                    label: isEs ? 'Pulso' : 'Pulse',
                                    accent: const Color(0xFFFF8A80),
                                    active: pulseOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(controller.toggleAmbientPulse);
                                    },
                                  ),
                                  _cinemaPill(
                                    icon: Icons.auto_awesome_rounded,
                                    label: isEs ? 'Natura' : 'Nature',
                                    accent: const Color(0xFF69F0AE),
                                    active: spkOn,
                                    onTap: () {
                                      _wakeHud();
                                      _safeCall(
                                        controller.toggleAmbientSparkle,
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),

                              // Tier 4 (Base of Pyramid): All 12 Living Visual Scenes centered across full width
                              Center(
                                child: SingleChildScrollView(
                                  key: const ValueKey(
                                    'chamber-cinema-scenes-bar',
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (int i = 0;
                                          i < cinemaModes.length;
                                          i++)
                                        Padding(
                                          padding: EdgeInsets.only(
                                            right: i == cinemaModes.length - 1
                                                ? 0
                                                : 6,
                                          ),
                                          child: _cinemaPill(
                                            key: ValueKey(
                                              'cinema-scene-${cinemaModes[i].name}',
                                            ),
                                            icon: cinemaModes[i].icon,
                                            label: cinemaModes[i].label(
                                              locale,
                                            ),
                                            accent: cinemaModes[i].accentColor,
                                            active: mode == cinemaModes[i],
                                            onTap: () {
                                              _wakeHud();
                                              _safeCall(
                                                () => controller
                                                    .setCenterVisualMode(
                                                      cinemaModes[i],
                                                    ),
                                              );
                                            },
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
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _cinemaPill({
    Key? key,
    required IconData icon,
    required String label,
    required Color accent,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(alpha: 0.26)
              : Colors.black.withValues(alpha: 0.44),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active
                ? accent.withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? Colors.white : accent),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white70,
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImmersionMixerPanel({
    required BuildContext context,
    required String locale,
    required bool isEs,
    required Color accent,
    required Color secondary,
    required bool liveMicOn,
    required bool userOmming,
    required double vocalHz,
    required double vocalHarmony,
    required double voiceSensitivity,
    required double maxWidth,
    required double maxHeight,
  }) {
    final controller = widget.controller;
    final masterVol = _readDouble(() => controller.currentVol.value, 0.5);
    final omOn = _readBool(() => controller.ambientOmmingEnabled.value);
    final omMix = _readDouble(() => controller.ambientOmmingMix.value, 0.55);
    final airOn = _readBool(() => controller.ambientAirEnabled.value);
    final airMix = _readDouble(() => controller.ambientAirMix.value, 0.35);
    final instOn = _readBool(() => controller.ambientInstrumentEnabled.value);
    final instMix =
        _readDouble(() => controller.ambientInstrumentMix.value, 0.45);
    final harmOn = _readBool(() => controller.ambientHarmonicEnabled.value);
    final harmMix =
        _readDouble(() => controller.ambientHarmonicMix.value, 0.45);
    final pulseOn = _readBool(() => controller.ambientPulseEnabled.value);
    final pulseMix = _readDouble(() => controller.ambientPulseMix.value, 0.42);
    final spkOn = _readBool(() => controller.ambientSparkleEnabled.value);
    final spkMix = _readDouble(() => controller.ambientSparkleMix.value, 0.40);

    String readLabel(String Function() fn, String fallback) {
      try {
        return fn();
      } catch (_) {
        return fallback;
      }
    }

    Widget layerStrip({
      required Key sliderKey,
      required IconData icon,
      required String title,
      required String voiceName,
      required Color color,
      required bool enabled,
      required double mix,
      required VoidCallback onToggle,
      required VoidCallback onCycleVoice,
      required ValueChanged<double> onMixChanged,
      VoidCallback? onStrike,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.fromLTRB(9, 6, 8, 5),
        decoration: BoxDecoration(
          color: enabled
              ? color.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled
                ? color.withValues(alpha: 0.48)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onToggle,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 14.5,
                        color: enabled ? color : Colors.white38,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        title,
                        style: TextStyle(
                          color: enabled ? Colors.white : Colors.white60,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onCycleVoice,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              voiceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: enabled ? Colors.white70 : Colors.white38,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 11,
                            color: enabled ? color : Colors.white30,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (onStrike != null)
                  IconButton(
                    tooltip: isEs ? 'Tocar ahora' : 'Strike now',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    icon: Icon(
                      Icons.notifications_active_outlined,
                      size: 14,
                      color: color,
                    ),
                    onPressed: onStrike,
                  ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: enabled
                          ? color.withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      enabled ? 'ON' : 'OFF',
                      style: TextStyle(
                        color: enabled ? Colors.white : Colors.white38,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2.5,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 11,
                      ),
                      activeTrackColor: enabled ? color : Colors.white24,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: enabled ? Colors.white : Colors.white38,
                    ),
                    child: Slider(
                      key: sliderKey,
                      value: mix.clamp(0.0, 1.0),
                      min: 0.0,
                      max: 1.0,
                      onChanged: (v) {
                        if (!enabled && v > 0.02) onToggle();
                        onMixChanged(v);
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${(mix * 100).round()}%',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: enabled ? Colors.white70 : Colors.white30,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey('chamber-cinema-mixer-panel'),
      width: maxWidth,
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: const Color(0xE80A0E1C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 16, color: accent),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    isEs ? 'Mixer de Sonidos y Voz' : 'Sound & Voice Mixer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('chamber-cinema-mixer-close'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white60,
                    size: 18,
                  ),
                  onPressed: _toggleMixer,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Master Volume (Root Frequency)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(9, 6, 8, 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.38),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.volume_up_rounded,
                              size: 14.5,
                              color: Colors.amberAccent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isEs
                                    ? 'Volumen Maestro (Frecuencia Raíz)'
                                    : 'Master Volume (Root Frequency)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${(masterVol * 100).round()}%',
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                color: Colors.amberAccent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 2.8,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 11,
                            ),
                            activeTrackColor: Colors.amberAccent,
                            inactiveTrackColor: Colors.white12,
                            thumbColor: Colors.white,
                          ),
                          child: Slider(
                            key: const ValueKey('mixer-slider-master'),
                            value: masterVol.clamp(0.0, 1.0),
                            min: 0.0,
                            max: 1.0,
                            onChanged: (v) =>
                                _safeCall(() => controller.setVolume(v)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 6 Real-Time DSP Sound Layers
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-omming'),
                    icon: Icons.record_voice_over_rounded,
                    title: 'Omming',
                    voiceName: readLabel(
                      () =>
                          '${controller.ambientMantra.value.glyph} ${controller.ambientMantra.value.label}',
                      'ॐ OM',
                    ),
                    color: const Color(0xFFBA68C8),
                    enabled: omOn,
                    mix: omMix,
                    onToggle: () => _safeCall(controller.toggleAmbientOmming),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientMantra),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientOmmingMix(v)),
                  ),
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-air'),
                    icon: Icons.air_rounded,
                    title: isEs ? 'Ambiente' : 'Ambience',
                    voiceName: readLabel(
                      () => controller.ambientAtmosphere.value.label(locale),
                      isEs ? 'Viento' : 'Wind',
                    ),
                    color: Colors.cyanAccent,
                    enabled: airOn,
                    mix: airMix,
                    onToggle: () => _safeCall(controller.toggleAmbientAir),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientAtmosphere),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientAirMix(v)),
                  ),
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-instrument'),
                    icon: Icons.music_note_rounded,
                    title: isEs ? 'Instrumento' : 'Instrument',
                    voiceName: readLabel(
                      () => controller.ambientInstrument.value.label(locale),
                      'Gong',
                    ),
                    color: secondary,
                    enabled: instOn,
                    mix: instMix,
                    onToggle: () =>
                        _safeCall(controller.toggleAmbientInstrument),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientInstrument),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientInstrumentMix(v)),
                    onStrike: () =>
                        _safeCall(controller.strikeAmbientInstrument),
                  ),
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-harmonic'),
                    icon: Icons.graphic_eq_rounded,
                    title: isEs ? 'Armónicos' : 'Harmonics',
                    voiceName: readLabel(
                      () => controller.ambientHarmonic.value.label(locale),
                      'Tanpura',
                    ),
                    color: const Color(0xFF64B5F6),
                    enabled: harmOn,
                    mix: harmMix,
                    onToggle: () =>
                        _safeCall(controller.toggleAmbientHarmonic),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientHarmonic),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientHarmonicMix(v)),
                  ),
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-pulse'),
                    icon: Icons.favorite_border_rounded,
                    title: isEs ? 'Pulso' : 'Pulse',
                    voiceName: readLabel(
                      () => controller.ambientPulse.value.label(locale),
                      isEs ? 'Latido' : 'Heartbeat',
                    ),
                    color: const Color(0xFFFF8A80),
                    enabled: pulseOn,
                    mix: pulseMix,
                    onToggle: () => _safeCall(controller.toggleAmbientPulse),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientPulse),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientPulseMix(v)),
                  ),
                  layerStrip(
                    sliderKey: const ValueKey('mixer-slider-sparkle'),
                    icon: Icons.auto_awesome_rounded,
                    title: isEs ? 'Natura' : 'Nature',
                    voiceName: readLabel(
                      () => controller.ambientSparkle.value.label(locale),
                      isEs ? 'Estelar' : 'Starlight',
                    ),
                    color: const Color(0xFF69F0AE),
                    enabled: spkOn,
                    mix: spkMix,
                    onToggle: () => _safeCall(controller.toggleAmbientSparkle),
                    onCycleVoice: () =>
                        _safeCall(controller.cycleAmbientSparkle),
                    onMixChanged: (v) =>
                        _safeCall(() => controller.setAmbientSparkleMix(v)),
                  ),

                  // Live Meditation Mic (Voice -> Visuals) Control Card
                  Container(
                    key: const ValueKey('mixer-voice-reactive-card'),
                    padding: const EdgeInsets.fromLTRB(9, 8, 8, 6),
                    decoration: BoxDecoration(
                      color: liveMicOn
                          ? const Color(0xFF00E676).withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: liveMicOn
                            ? const Color(0xFF00E676).withValues(alpha: 0.55)
                            : Colors.white12,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              liveMicOn
                                  ? Icons.graphic_eq_rounded
                                  : Icons.mic_none_rounded,
                              size: 15,
                              color: liveMicOn
                                  ? const Color(0xFF69F0AE)
                                  : Colors.white60,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isEs
                                    ? 'Micrófono vivo (Voz → Visuales)'
                                    : 'Live Mic (Voice → Visuals)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            FilledButton.tonal(
                              key: const ValueKey('mixer-voice-mic-toggle'),
                              onPressed: () =>
                                  _safeCall(controller.toggleOmmingPractice),
                              style: FilledButton.styleFrom(
                                backgroundColor: liveMicOn
                                    ? const Color(0xFF00E676)
                                        .withValues(alpha: 0.28)
                                    : Colors.white12,
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                minimumSize: const Size(0, 26),
                              ),
                              child: Text(
                                liveMicOn
                                    ? (isEs ? 'Activo' : 'Active')
                                    : (isEs ? 'Activar' : 'Enable'),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          liveMicOn
                              ? (userOmming && vocalHz > 40
                                    ? (isEs
                                          ? 'ॐ Resonando a ${vocalHz.round()} Hz · ${(vocalHarmony * 100).round()}% armonía'
                                          : 'ॐ Resonating at ${vocalHz.round()} Hz · ${(vocalHarmony * 100).round()}% harmony')
                                    : (isEs
                                          ? 'Escuchando continuamente: tu voz expande e ilumina los visuales'
                                          : 'Continuously listening: your voice expands & illuminates visuals'))
                              : (isEs
                                    ? 'Deja el mic activo al meditar para que tu voz o canto OM transforme la escena'
                                    : 'Keep mic active while meditating so your voice or OM transforms the scene'),
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                          ),
                        ),
                        if (liveMicOn) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _smoothVoiceRms.clamp(0.03, 1.0),
                              minHeight: 5,
                              backgroundColor: Colors.white12,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                userOmming
                                    ? const Color(0xFF00E676)
                                    : const Color(0xFF64FFDA),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              isEs ? 'Sensibilidad' : 'Sensitivity',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 2.2,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 5.5,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 10,
                                  ),
                                  activeTrackColor: const Color(0xFF69F0AE),
                                  inactiveTrackColor: Colors.white12,
                                  thumbColor: Colors.white,
                                ),
                                child: Slider(
                                  value: voiceSensitivity.clamp(0.4, 2.0),
                                  min: 0.4,
                                  max: 2.0,
                                  onChanged: (v) => _safeCall(
                                    () => controller.setVoiceVisualSensitivity(v),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              '${voiceSensitivity.toStringAsFixed(1)}×',
                              style: const TextStyle(
                                fontFamily: 'Courier',
                                color: Color(0xFF69F0AE),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _readDouble(double Function() reader, double fallback) {
    try {
      return reader();
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _promptNumericValue({
    required BuildContext context,
    required String label,
    required double currentValue,
    required ValueChanged<String> onSubmit,
  }) async {
    _hideHudTimer?.cancel();
    final textCtrl = TextEditingController(
      text: formatChamberFrequency(currentValue),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF141826),
        title: Text(label, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontFamily: 'Courier'),
          decoration: const InputDecoration(suffixText: 'Hz'),
          onSubmitted: (v) => Navigator.of(dialogCtx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(GeneratorTranslationConstants.cancelControl.tr),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(textCtrl.text),
            child: Text(GeneratorTranslationConstants.applyControl.tr),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (mounted) {
      if (result != null && result.trim().isNotEmpty) {
        onSubmit(result.trim());
      }
      _wakeHud();
    }
  }

  Widget _buildImmersionTunerBar({
    required BuildContext context,
    required bool isEs,
    required double rootHz,
    required double beatHz,
    required bool recording,
    required double detectedHz,
    required Color accent,
  }) {
    final controller = widget.controller;
    final rootLabel = AppTranslationConstants.rootFrequency.tr;
    final beatLabel = AppTranslationConstants.binauralBeat.tr;

    Widget tunerChip({
      required Key key,
      required String label,
      required double value,
      required bool allowLargeHoldStep,
      required VoidCallback onDecrease,
      required VoidCallback onIncrease,
      required ValueChanged<double> onStepDecrease,
      required ValueChanged<double> onStepIncrease,
      required ValueChanged<String> onSubmit,
    }) {
      return Container(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.34)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AcceleratingHoldIconButton(
                  tooltip:
                      '${GeneratorTranslationConstants.decreaseControl.tr}: $label',
                  icon: Icon(Icons.remove, size: 17, color: accent),
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 32,
                  ),
                  allowLargeHoldStep: allowLargeHoldStep,
                  onStep: () {
                    _wakeHud();
                    onDecrease();
                  },
                  onStepDelta: (step) {
                    _wakeHud();
                    onStepDecrease(step);
                  },
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _promptNumericValue(
                      context: context,
                      label: label,
                      currentValue: value,
                      onSubmit: onSubmit,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${formatChamberFrequency(value)} Hz',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Courier',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AcceleratingHoldIconButton(
                  tooltip:
                      '${GeneratorTranslationConstants.increaseControl.tr}: $label',
                  icon: Icon(Icons.add, size: 17, color: accent),
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 32,
                  ),
                  allowLargeHoldStep: allowLargeHoldStep,
                  onStep: () {
                    _wakeHud();
                    onIncrease();
                  },
                  onStepDelta: (step) {
                    _wakeHud();
                    onStepIncrease(step);
                  },
                ),
              ],
            ),
          ],
        ),
      );
    }

    final rootChip = tunerChip(
      key: const ValueKey('chamber-cinema-root-freq'),
      label: rootLabel,
      value: rootHz,
      allowLargeHoldStep: true,
      onDecrease: () => _safeCall(() {
        controller.selectRootFrequency();
        controller.decreaseSelected();
      }),
      onIncrease: () => _safeCall(() {
        controller.selectRootFrequency();
        controller.increaseSelected();
      }),
      onStepDecrease: (step) => _safeCall(() {
        controller.selectRootFrequency();
        controller.decreaseSelected(step: step);
      }),
      onStepIncrease: (step) => _safeCall(() {
        controller.selectRootFrequency();
        controller.increaseSelected(step: step);
      }),
      onSubmit: (text) => _safeCall(() => controller.setFrequencyFromText(text)),
    );

    final beatChip = tunerChip(
      key: const ValueKey('chamber-cinema-beat-freq'),
      label: beatLabel,
      value: beatHz,
      allowLargeHoldStep: false,
      onDecrease: () => _safeCall(() {
        controller.selectBinauralBeat();
        controller.decreaseSelected();
      }),
      onIncrease: () => _safeCall(() {
        controller.selectBinauralBeat();
        controller.increaseSelected();
      }),
      onStepDecrease: (step) => _safeCall(() {
        controller.selectBinauralBeat();
        controller.decreaseSelected(step: step);
      }),
      onStepIncrease: (step) => _safeCall(() {
        controller.selectBinauralBeat();
        controller.increaseSelected(step: step);
      }),
      onSubmit: (text) => _safeCall(() {
        final v = double.tryParse(text.replaceAll(',', '.'));
        if (v != null && v.isFinite) {
          controller.setBinauralBeat(
            beat: v.clamp(0.0, NeomGeneratorConstants.binauralBeatMax),
          );
        }
      }),
    );

    final micButton = ChamberVoiceMicButton(
      key: const ValueKey('chamber-cinema-voice'),
      recording: recording,
      onPressed: () {
        _wakeHud();
        _safeCall(() {
          if (recording) {
            controller.stopRecording(applyDetectedFrequency: false);
          } else {
            controller.startRecording();
          }
        });
      },
    );

    return Center(
      child: ConstrainedBox(
        key: const ValueKey('chamber-cinema-tuner'),
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (recording)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.redAccent.withValues(alpha: 0.72),
                    ),
                  ),
                  child: Text(
                    detectedHz > 0
                        ? (isEs
                              ? 'Escuchando · ${detectedHz.toStringAsFixed(1)} Hz'
                              : 'Listening · ${detectedHz.toStringAsFixed(1)} Hz')
                        : (isEs
                              ? 'Escuchando tu frecuencia…'
                              : 'Listening to your voice…'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Courier',
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: rootChip),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: micButton,
                ),
                Expanded(child: beatChip),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _omSymbolToggleBtn({
    Key? key,
    required bool visible,
    required Color accent,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        key: key,
        color: visible
            ? accent.withValues(alpha: 0.22)
            : Colors.black.withValues(alpha: 0.44),
        shape: CircleBorder(
          side: BorderSide(
            color: visible ? accent.withValues(alpha: 0.80) : Colors.white24,
            width: visible ? 1.3 : 1.0,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Stack(
              alignment: Alignment.center,
              children: [
                FaIcon(
                  FontAwesomeIcons.om,
                  size: 17,
                  color: visible ? Colors.white : Colors.white38,
                ),
                if (!visible)
                  CustomPaint(
                    size: const Size(24, 24),
                    painter: _DiagonalSlashPainter(
                      color: Colors.white54,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _symbolOrb({
    Key? key,
    required String glyph,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        key: key,
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? color.withValues(alpha: 0.32)
                : Colors.black.withValues(alpha: 0.45),
            border: Border.all(
              color: selected ? color : color.withValues(alpha: 0.35),
              width: selected ? 1.6 : 0.9,
            ),
            boxShadow: selected
                ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 10)]
                : null,
          ),
          child: NeomSacredGlyph(
            glyph: glyph,
            size: glyph.length > 2 ? 17 : 18,
            color: selected ? Colors.white : color,
            glowColor: color,
          ),
        ),
      ),
    );
  }
}

class _DiagonalSlashPainter extends CustomPainter {
  final Color color;
  const _DiagonalSlashPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.18, size.height * 0.82),
      Offset(size.width * 0.82, size.height * 0.18),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalSlashPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ImmersionRipple {
  final Offset origin;
  final double birthTime;
  final Color color;

  const _ImmersionRipple({
    required this.origin,
    required this.birthTime,
    required this.color,
  });
}

class _ImmersionRipplePainter extends CustomPainter {
  final List<_ImmersionRipple> ripples;
  final double now;

  const _ImmersionRipplePainter({required this.ripples, required this.now});

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in ripples) {
      final age = now - r.birthTime;
      if (age < 0 || age > 2.0) continue;
      final u = age / 2.0;
      final eased = 1.0 - pow(1.0 - u, 3.0).toDouble();
      final radius = 14.0 + eased * 140.0;
      final alpha = (1.0 - u) * (1.0 - u) * 0.55;
      canvas.drawCircle(
        r.origin,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - u * 0.6)
          ..color = r.color.withValues(alpha: alpha),
      );
      if (u < 0.7) {
        canvas.drawCircle(
          r.origin,
          radius * 0.62,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = Colors.white.withValues(alpha: alpha * 0.55),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ImmersionRipplePainter oldDelegate) => true;
}
