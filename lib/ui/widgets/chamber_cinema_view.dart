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

                  final state = NeomAmbientVisualState(
                    mode: mode,
                    preset: preset,
                    carrierHz: hz,
                    binauralBeatHz: beat,
                    timeSeconds: t,
                    isPlaying: playing,
                    ommingLevel: playing ? 0.50 : 0.22,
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
                              ommingLevel: playing ? 0.50 : 0.22,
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
  Timer? _hideHudTimer;
  final List<_ImmersionRipple> _ripples = [];
  double _lastRippleSpawnTime = -10.0;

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
    if (!widget.controller.isPlaying.value ||
        _readBool(() => widget.controller.isRecording.value)) {
      return;
    }
    _hideHudTimer = Timer(const Duration(milliseconds: 4800), () {
      if (mounted &&
          widget.controller.isPlaying.value &&
          !_readBool(() => widget.controller.isRecording.value)) {
        setState(() => _hudVisible = false);
      }
    });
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
            final detectedHz = _readDouble(
              () => controller.detectedFrequency.value,
              0.0,
            );
            final rootHz = controller.currentFreq.value;
            final beatHz = controller.currentBeat.value;
            final effectiveHudVisible = _hudVisible || recording;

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
                    _toggleHud();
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

                        final visualState = NeomAmbientVisualState(
                          mode: mode,
                          preset: preset,
                          carrierHz: controller.currentFreq.value,
                          binauralBeatHz: controller.currentBeat.value,
                          timeSeconds: t,
                          isPlaying: playing,
                          ommingLevel: playing ? 0.58 : 0.28,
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
                                    ommingLevel: playing ? 0.6 : 0.3,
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
                      active: playing,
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
                          final accent =
                              customSymbol ? glow : AppColor.bondiBlue;
                          final orbSize = 132.0 + pulse * 10.0;
                          return Semantics(
                            button: true,
                            label: requested
                                ? (isEs ? 'Pausar sesión' : 'Pause session')
                                : (isEs ? 'Iniciar sesión' : 'Start session'),
                            child: GestureDetector(
                              key: const ValueKey('chamber-cinema-center-symbol'),
                              onTap: _handlePlayToggle,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                width: orbSize,
                                height: orbSize,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      accent.withValues(
                                        alpha: requested
                                            ? (0.32 + pulse * 0.22)
                                            : 0.14,
                                      ),
                                      primary.withValues(
                                        alpha: requested ? 0.24 : 0.10,
                                      ),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.62, 1.0],
                                  ),
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: requested
                                          ? (0.60 + pulse * 0.32)
                                          : 0.30,
                                    ),
                                    width: requested ? 1.8 : 1.0,
                                  ),
                                  boxShadow: requested
                                      ? [
                                          BoxShadow(
                                            color: accent.withValues(
                                              alpha: 0.30 + pulse * 0.28,
                                            ),
                                            blurRadius: 28 + pulse * 22,
                                            spreadRadius: 4 + pulse * 6,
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

                // ── 4. Whisper-Quiet Auto-Fading Top Bar (Zero Technical Chrome) ──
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
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Row(
                            children: [
                              _cinemaPill(
                                key: const ValueKey('chamber-cinema-exit'),
                                icon: Icons.fullscreen_exit_rounded,
                                label: isEs ? 'Salir' : 'Exit',
                                accent: Colors.white70,
                                active: false,
                                onTap: _exitCinema,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (final m in cinemaModes)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          child: _cinemaPill(
                                            key: ValueKey(
                                              'cinema-scene-${m.name}',
                                            ),
                                            icon: m.icon,
                                            label: m.label(locale),
                                            accent: m.accentColor,
                                            active: mode == m,
                                            onTap: () {
                                              _wakeHud();
                                              _safeCall(
                                                () => controller
                                                    .setCenterVisualMode(m),
                                              );
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _cinemaPill(
                                key: const ValueKey(
                                  'chamber-cinema-auto-journey',
                                ),
                                icon: Icons.all_inclusive_rounded,
                                label: isEs ? 'Viaje' : 'Auto',
                                accent: const Color(0xFF64FFDA),
                                active: autoJourney,
                                onTap: () {
                                  _wakeHud();
                                  _safeCall(controller.toggleAutoJourney);
                                },
                              ),
                              const SizedBox(width: 8),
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
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // ── 5. Organic Bottom Dock (Frequency / Mic / Beat + Symbols + Sound Layers + Play) ──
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
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.72),
                              ],
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Compact Translucent Frequency / Microphone / Binaural Tuner
                              _buildImmersionTunerBar(
                                context: context,
                                isEs: isEs,
                                rootHz: rootHz,
                                beatHz: beatHz,
                                recording: recording,
                                detectedHz: detectedHz,
                                accent: customSymbol ? glow : AppColor.bondiBlue,
                              ),
                              const SizedBox(height: 10),

                              // Symbol & Color Aura orbs (OM first by default!)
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
                              const SizedBox(height: 10),

                              // 6 Gradual Sound Layers + Soft Play/Pause Orb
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
        ),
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
