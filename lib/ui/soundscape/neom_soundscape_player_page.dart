import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/neom_sine_engine.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../../utils/musical_note_helper.dart';
import 'neom_mandala_vortex_painter.dart';

/// Fullscreen hypnotic audiovisual player for Cyberneom's real-time hybrid
/// soundscape engine (Binaural Drone + Vocal Formant Omming + Atmosphere +
/// Bundled WAV / DSP Gong, Singing Bowl, Bansuri Flute & Wind Chimes).
///
/// Tap the cosmic mandala canvas to enter pure distraction-free meditation mode.
class NeomSoundscapePlayerPage extends StatefulWidget {
  final NeomSoundscapePreset? initialPreset;
  final bool autoStart;

  const NeomSoundscapePlayerPage({
    super.key,
    this.initialPreset,
    this.autoStart = true,
  });

  @override
  State<NeomSoundscapePlayerPage> createState() =>
      _NeomSoundscapePlayerPageState();
}

class _NeomSoundscapePlayerPageState extends State<NeomSoundscapePlayerPage>
    with SingleTickerProviderStateMixin {
  final NeomSineEngine _engine = NeomSineEngine.shared;

  late NeomSoundscapePreset _preset;
  late Ticker _ticker;
  double _timeSeconds = 0.0;
  Duration _lastTick = Duration.zero;

  bool _hudVisible = true;
  bool _isPlaying = false;
  bool _handOffToChamber = false;

  // Live customizable parameters (initialized from active preset)
  late double _carrierHz;
  late double _binauralBeatHz;
  late double _masterVolume;
  late double _droneMix;
  late double _droneWarmth;
  late double _ommingMix;
  late double _ommingCycleSeconds;
  late NeomMantraVoice _mantra;
  late NeomAtmosphereType _atmosphere;
  late double _airMix;
  late NeomInstrumentType _instrument;
  late double _instrumentMix;
  late double _instrumentIntervalSeconds;

  // Session timer (0 = infinite)
  int _timerMinutes = 0;
  int _elapsedSeconds = 0;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _preset = _resolveInitialPreset();
    _loadPresetIntoState(_preset, resetEngine: true);
    unawaited(_engine.soundscape.ensureDefaultAssetsLoaded().then((_) {
      if (mounted) setState(() {});
    }));

    _ticker = createTicker((elapsed) {
      final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
      _lastTick = elapsed;
      if (!mounted) return;
      final speed = _engine.isPlaying ? 1.0 : 0.25;
      setState(() {
        _timeSeconds += dt.clamp(0.0, 0.05) * speed;
        _isPlaying = _engine.isPlaying;
      });
    })..start();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_engine.isPlaying) return;
      setState(() => _elapsedSeconds++);
      if (_timerMinutes > 0 && _elapsedSeconds >= _timerMinutes * 60) {
        unawaited(_stopPlayback());
      }
    });

    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_startPlayback());
      });
    }
  }

  NeomSoundscapePreset _resolveInitialPreset() {
    if (widget.initialPreset != null) return widget.initialPreset!;
    final args = Sint.arguments;
    if (args is NeomSoundscapePreset) return args;
    if (args is String) {
      return NeomSoundscapeCatalog.byId(args) ??
          NeomSoundscapeCatalog.thirdEyeOm;
    }
    if (args is Map) {
      final raw = args['preset'];
      if (raw is NeomSoundscapePreset) return raw;
      final id = args['presetId'] ?? args['id'];
      if (id is String) {
        return NeomSoundscapeCatalog.byId(id) ??
            NeomSoundscapeCatalog.thirdEyeOm;
      }
    }
    return NeomSoundscapeCatalog.thirdEyeOm;
  }

  void _loadPresetIntoState(
    NeomSoundscapePreset preset, {
    bool resetEngine = false,
  }) {
    _preset = preset;
    _carrierHz = preset.carrierHz;
    _binauralBeatHz = preset.binauralBeatHz;
    _masterVolume = _engine.volume.clamp(0.45, 0.9);
    _droneMix = preset.droneMix;
    _droneWarmth = preset.droneWarmth;
    _ommingMix = preset.ommingMix;
    _ommingCycleSeconds = preset.ommingCycleSeconds;
    _mantra = preset.mantra;
    _atmosphere = preset.atmosphere;
    _airMix = preset.airMix;
    _instrument = preset.instrument;
    _instrumentMix = preset.instrumentMix;
    _instrumentIntervalSeconds = preset.instrumentIntervalSeconds;

    if (resetEngine) {
      _engine.soundscape.reset();
    }
    _syncToEngine();
  }

  void _syncToEngine() {
    _engine.multiFrequencyMode = false;
    _engine.frequency = _carrierHz;
    _engine.beat = _binauralBeatHz;
    _engine.volume = _masterVolume;
    _engine.fadeInSeconds = 1.5;
    _engine.fadeOutSeconds = 0.0;
    _engine.fadeOutEndFrame = null;
    _engine.frameLimit = null;

    final sc = _engine.soundscape;
    sc.enabled = true;
    sc.droneMix = _droneMix;
    sc.droneWarmth = _droneWarmth;
    sc.mantra = _mantra;
    sc.ommingMix = _ommingMix;
    sc.ommingCycleSeconds = _ommingCycleSeconds;
    sc.atmosphere = _atmosphere;
    sc.airMix = _airMix;
    sc.instrument = _instrument;
    sc.instrumentMix = _instrumentMix;
    sc.instrumentIntervalSeconds = _instrumentIntervalSeconds;
  }

  Future<void> _startPlayback() async {
    _syncToEngine();
    try {
      await _engine.start();
      if (mounted) setState(() => _isPlaying = _engine.isPlaying);
    } catch (_) {
      // Browser autoplay restriction or audio focus issue — user can tap Play.
      if (mounted) setState(() => _isPlaying = _engine.isPlaying);
    }
  }

  Future<void> _stopPlayback() async {
    await _engine.stop();
    if (mounted) setState(() => _isPlaying = false);
  }

  Future<void> _togglePlayback() async {
    if (_engine.isPlaying) {
      await _stopPlayback();
    } else {
      await _startPlayback();
    }
  }

  void _selectPreset(NeomSoundscapePreset next) {
    setState(() {
      _loadPresetIntoState(next, resetEngine: false);
      _elapsedSeconds = 0;
    });
    if (!_engine.isPlaying) {
      unawaited(_startPlayback());
    } else {
      // Gently ring the new preset's signature instrument on switch
      if (next.instrument != NeomInstrumentType.none) {
        _engine.soundscape.triggerInstrument(next.instrument);
      }
    }
  }

  void _openInChamber() {
    _handOffToChamber = true;
    Sint.toNamed(AppRouteConstants.generator);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clockTimer?.cancel();
    if (!_handOffToChamber) {
      unawaited(_engine.stop());
      _engine.soundscape.enabled = false;
    }
    super.dispose();
  }

  String _formatElapsed() {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    if (_timerMinutes > 0) {
      final remaining = (_timerMinutes * 60 - _elapsedSeconds).clamp(0, 36000);
      final rm = (remaining ~/ 60).toString().padLeft(2, '0');
      final rs = (remaining % 60).toString().padLeft(2, '0');
      return '$rm:$rs';
    }
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final snap = _engine.soundscape.snapshot;
    final audioSnap = _engine.audioSession;
    final note = MusicalNoteHelper.fromFrequency(_carrierHz);
    final bandState = NeomNeuroState.fromBinauralBeatHz(_binauralBeatHz);
    final primary = Color(_preset.primaryColorValue);
    final secondary = Color(_preset.secondaryColorValue);
    final glow = Color(_preset.glowColorValue);

    final activeGlyph = _mantra != NeomMantraVoice.none
        ? _mantra.glyph
        : _preset.centerGlyph;

    return Scaffold(
      backgroundColor: const Color(0xFF04050B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ─── Live 60 FPS Cosmic Nebula Vortex + Reactive Mandala ───
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _hudVisible = !_hudVisible),
            child: CustomPaint(
              painter: NeomMandalaVortexPainter(
                timeSeconds: _timeSeconds,
                primaryColor: primary,
                secondaryColor: secondary,
                glowColor: glow,
                petalCount: _preset.petalCount,
                style: _preset.visualStyle,
                centerGlyph: activeGlyph,
                ommingLevel: _isPlaying ? snap.ommingLevel : 0.22,
                instrumentPulse: _isPlaying ? snap.instrumentPulse : 0.0,
                beatPhase: audioSnap.beatPhase,
              ),
              size: Size.infinite,
            ),
          ),

          // ─── Top Bar HUD ───
          AnimatedOpacity(
            duration: const Duration(milliseconds: 280),
            opacity: _hudVisible ? 1.0 : 0.0,
            child: IgnorePointer(
              ignoring: !_hudVisible,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Row(
                        children: [
                          _glassIconBtn(
                            icon: Icons.arrow_back_rounded,
                            tooltip: isEs ? 'Volver' : 'Back',
                            onTap: () => Sint.back(),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _preset.getName(locale),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_carrierHz.toStringAsFixed(1)} Hz${note != null ? ' · ${note.bilingualLabel}' : ''} · Δ ${_binauralBeatHz.toStringAsFixed(1)} Hz ${bandState.name.toUpperCase()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: glow.withValues(alpha: 0.92),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _timerChip(glow, isEs),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Live layer activity indicator strip
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          _layerStatusChip(
                            label: 'Drone ${(_droneMix * 100).round()}%',
                            active: _droneMix > 0.02,
                            color: primary,
                          ),
                          if (_mantra != NeomMantraVoice.none && _ommingMix > 0.02)
                            _layerStatusChip(
                              label: 'Omming ${_mantra.label}',
                              active: snap.ommingLevel > 0.12,
                              color: glow,
                            ),
                          if (_atmosphere != NeomAtmosphereType.none && _airMix > 0.02)
                            _layerStatusChip(
                              label: _atmosphere.label(locale),
                              active: _isPlaying,
                              color: Colors.cyanAccent,
                            ),
                          if (_instrument != NeomInstrumentType.none &&
                              _instrumentMix > 0.02)
                            _layerStatusChip(
                              label: _instrument.label(locale),
                              active: snap.instrumentPulse > 0.12,
                              color: secondary,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Bottom Controls & Quick Preset Strip ───
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 280),
              opacity: _hudVisible ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !_hudVisible,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    16,
                    14,
                    MediaQuery.of(context).padding.bottom + 14,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0xCC04050B),
                        Color(0xF204050B),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Quick Preset Switcher Strip
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: NeomSoundscapeCatalog.all.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final item = NeomSoundscapeCatalog.all[idx];
                            final selected = item.id == _preset.id;
                            final c = Color(item.primaryColorValue);
                            return InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _selectPreset(item),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? c.withValues(alpha: 0.42)
                                      : Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: selected
                                        ? Color(item.glowColorValue)
                                        : Colors.white12,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      item.centerGlyph,
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Color(item.glowColorValue),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.getName(locale).split('·').first.trim(),
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Colors.white70,
                                        fontSize: 11.5,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Primary Action Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Manual Gong / Bowl / Flute Strike
                          _actionPill(
                            icon: Icons.notifications_active_outlined,
                            label: _instrument == NeomInstrumentType.none
                                ? (isEs ? 'Gong' : 'Gong')
                                : _instrument.label(locale).split(' ').first,
                            color: secondary,
                            onTap: () {
                              final target = _instrument == NeomInstrumentType.none
                                  ? NeomInstrumentType.tibetanGong
                                  : _instrument;
                              if (!_engine.isPlaying) {
                                unawaited(_startPlayback());
                              }
                              _engine.soundscape.triggerInstrument(target);
                            },
                          ),
                          const SizedBox(width: 14),

                          // Central Play / Pause OM Orb
                          GestureDetector(
                            key: const ValueKey('soundscape-play-toggle'),
                            onTap: _togglePlayback,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 66,
                              height: 66,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    glow.withValues(alpha: _isPlaying ? 0.92 : 0.65),
                                    primary,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: glow.withValues(
                                      alpha: _isPlaying ? 0.55 : 0.25,
                                    ),
                                    blurRadius: _isPlaying ? 22 : 10,
                                    spreadRadius: _isPlaying ? 2 : 0,
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  width: 1.6,
                                ),
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Live Custom Mixer Button
                          _actionPill(
                            key: const ValueKey('soundscape-mixer-button'),
                            icon: Icons.tune_rounded,
                            label: isEs ? 'Mezcla' : 'Mixer',
                            color: glow,
                            onTap: () => _openMixerSheet(context, locale, isEs),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isEs
                                ? 'Toca el mandala para ocultar controles'
                                : 'Tap the mandala to hide controls',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: _openInChamber,
                            child: Text(
                              isEs ? 'Cámara Neom →' : 'Neom Chamber →',
                              style: TextStyle(
                                color: glow.withValues(alpha: 0.85),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassIconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.42),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white, size: 22),
        onPressed: onTap,
      ),
    );
  }

  Widget _timerChip(Color glow, bool isEs) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        const options = [0, 10, 20, 30, 60];
        final nextIdx = (options.indexOf(_timerMinutes) + 1) % options.length;
        setState(() {
          _timerMinutes = options[nextIdx];
          _elapsedSeconds = 0;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: glow.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, color: glow, size: 15),
            const SizedBox(width: 5),
            Text(
              _timerMinutes == 0
                  ? '∞ ${_formatElapsed()}'
                  : _formatElapsed(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontFamily: 'Courier',
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _layerStatusChip({
    required String label,
    required bool active,
    required Color color,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: 0.28)
            : Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? color.withValues(alpha: 0.85) : Colors.white12,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? Colors.white : Colors.white60,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _actionPill({
    Key? key,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: Colors.black.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  REAL-TIME 4-LAYER CUSTOM MIXER SHEET
  // ═══════════════════════════════════════════════════════════

  void _openMixerSheet(BuildContext context, String locale, bool isEs) {
    final glow = Color(_preset.glowColorValue);
    final primary = Color(_preset.primaryColorValue);
    final secondary = Color(_preset.secondaryColorValue);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xF50B0D18),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            void update(VoidCallback fn) {
              setState(fn);
              setSheetState(() {});
              _syncToEngine();
            }

            final note = MusicalNoteHelper.fromFrequency(_carrierHz);
            final assetsActive = _engine.soundscape.hasLoadedAssets;

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.48,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.tune_rounded, color: glow, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEs
                                ? 'Mezclador Híbrido en Tiempo Real'
                                : 'Real-Time Hybrid Mixer',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (assetsActive
                                    ? Colors.greenAccent
                                    : Colors.amberAccent)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            assetsActive ? 'WAV + DSP' : 'DSP Live',
                            style: TextStyle(
                              color: assetsActive
                                  ? Colors.greenAccent
                                  : Colors.amberAccent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ─── 1. CARRIER & BINAURAL DRONE ───
                    _mixerSectionHeader(
                      isEs
                          ? '1. Frecuencia de Fondo & Binaural'
                          : '1. Carrier Frequency & Binaural Drone',
                      '${_carrierHz.toStringAsFixed(1)} Hz${note != null ? ' · ${note.label}' : ''} · Δ ${_binauralBeatHz.toStringAsFixed(1)} Hz',
                      primary,
                    ),
                    _sliderRow(
                      label: isEs ? 'Frecuencia base' : 'Base frequency',
                      valueText: '${_carrierHz.toStringAsFixed(1)} Hz',
                      value: _carrierHz.clamp(60.0, 600.0),
                      min: 60.0,
                      max: 600.0,
                      color: glow,
                      onChanged: (v) => update(() => _carrierHz = v),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: const [
                        (126.22, '126.2'),
                        (136.10, '136.1 OM'),
                        (174.0, '174'),
                        (194.18, '194.2'),
                        (221.23, '221.2'),
                        (432.0, '432'),
                        (528.0, '528'),
                      ].map((entry) {
                        final selected = (_carrierHz - entry.$1).abs() < 0.8;
                        return ChoiceChip(
                          label: Text(entry.$2, style: const TextStyle(fontSize: 11)),
                          selected: selected,
                          selectedColor: glow.withValues(alpha: 0.28),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) => update(() => _carrierHz = entry.$1),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    _sliderRow(
                      label: isEs ? 'Batimiento binaural (Δ)' : 'Binaural beat (Δ)',
                      valueText: '${_binauralBeatHz.toStringAsFixed(1)} Hz',
                      value: _binauralBeatHz.clamp(0.0, 40.0),
                      min: 0.0,
                      max: 40.0,
                      color: glow,
                      onChanged: (v) => update(() => _binauralBeatHz = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Nivel del drone' : 'Drone level',
                      valueText: '${(_droneMix * 100).round()}%',
                      value: _droneMix,
                      min: 0.0,
                      max: 1.0,
                      color: primary,
                      onChanged: (v) => update(() => _droneMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Calidez armónica (Sub + 5ª)' : 'Harmonic warmth',
                      valueText: '${(_droneWarmth * 100).round()}%',
                      value: _droneWarmth,
                      min: 0.0,
                      max: 1.0,
                      color: primary,
                      onChanged: (v) => update(() => _droneWarmth = v),
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 2. OMMING / SEED MANTRA CHOIR ───
                    _mixerSectionHeader(
                      isEs
                          ? '2. Omming / Coro Vocal (Afinado en Vivo)'
                          : '2. Vocal Omming / Seed Mantra Choir',
                      '${NeomSoundscapeEngine.foldToVocalRegister(_carrierHz).toStringAsFixed(1)} Hz · ${_ommingCycleSeconds.toStringAsFixed(1)}s',
                      glow,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: NeomMantraVoice.values.map((m) {
                        final selected = _mantra == m;
                        return ChoiceChip(
                          label: Text(
                            m == NeomMantraVoice.none
                                ? (isEs ? 'Apagado' : 'Off')
                                : '${m.glyph} ${m.label}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: glow.withValues(alpha: 0.30),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) => update(() => _mantra = m),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Volumen Omming' : 'Omming level',
                      valueText: '${(_ommingMix * 100).round()}%',
                      value: _ommingMix,
                      min: 0.0,
                      max: 1.0,
                      color: glow,
                      onChanged: (v) => update(() => _ommingMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Ciclo respiratorio' : 'Breath cycle',
                      valueText: '${_ommingCycleSeconds.toStringAsFixed(1)} s',
                      value: _ommingCycleSeconds.clamp(6.0, 18.0),
                      min: 6.0,
                      max: 18.0,
                      color: glow,
                      onChanged: (v) => update(() => _ommingCycleSeconds = v),
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 3. ATMOSPHERE / AIR BED ───
                    _mixerSectionHeader(
                      isEs ? '3. Ambiente / Aire Continuo' : '3. Continuous Atmosphere',
                      _atmosphere.label(locale),
                      Colors.cyanAccent,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: NeomAtmosphereType.values.map((a) {
                        final selected = _atmosphere == a;
                        return ChoiceChip(
                          label: Text(a.label(locale), style: const TextStyle(fontSize: 11.5)),
                          selected: selected,
                          selectedColor: Colors.cyanAccent.withValues(alpha: 0.25),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) => update(() => _atmosphere = a),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Nivel de ambiente' : 'Ambience level',
                      valueText: '${(_airMix * 100).round()}%',
                      value: _airMix,
                      min: 0.0,
                      max: 1.0,
                      color: Colors.cyanAccent,
                      onChanged: (v) => update(() => _airMix = v),
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 4. ORGANIC INSTRUMENTS (GONG / BOWL / FLUTE / CHIMES) ───
                    _mixerSectionHeader(
                      isEs
                          ? '4. Instrumentos (Gong, Cuenco, Flauta)'
                          : '4. Organic Instruments (Gong, Bowl, Flute)',
                      _instrument.label(locale),
                      secondary,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: NeomInstrumentType.values.map((inst) {
                        final selected = _instrument == inst;
                        return ChoiceChip(
                          label: Text(
                            inst.label(locale),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: secondary.withValues(alpha: 0.28),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) {
                            update(() => _instrument = inst);
                            if (inst != NeomInstrumentType.none && _engine.isPlaying) {
                              _engine.soundscape.triggerInstrument(inst);
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Nivel de instrumento' : 'Instrument level',
                      valueText: '${(_instrumentMix * 100).round()}%',
                      value: _instrumentMix,
                      min: 0.0,
                      max: 1.0,
                      color: secondary,
                      onChanged: (v) => update(() => _instrumentMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Frecuencia de aparición' : 'Trigger interval',
                      valueText: '${_instrumentIntervalSeconds.round()} s',
                      value: _instrumentIntervalSeconds.clamp(6.0, 30.0),
                      min: 6.0,
                      max: 30.0,
                      color: secondary,
                      onChanged: (v) => update(() => _instrumentIntervalSeconds = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              if (_instrument != NeomInstrumentType.none) {
                                _engine.soundscape.triggerInstrument(_instrument);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: secondary,
                              side: BorderSide(color: secondary.withValues(alpha: 0.55)),
                            ),
                            icon: const Icon(Icons.notifications_active_outlined, size: 18),
                            label: Text(isEs ? 'Tocar ahora' : 'Trigger now'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _openInChamber();
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: glow,
                              foregroundColor: Colors.black,
                            ),
                            icon: const Icon(Icons.graphic_eq, size: 18),
                            label: Text(isEs ? 'Ver en Cámara' : 'Open Chamber'),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 24),
                    _sliderRow(
                      label: isEs ? 'Volumen Maestro' : 'Master Volume',
                      valueText: '${(_masterVolume * 100).round()}%',
                      value: _masterVolume,
                      min: 0.1,
                      max: 1.0,
                      color: Colors.white,
                      onChanged: (v) => update(() => _masterVolume = v),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _mixerSectionHeader(String title, String trailing, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 15,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            trailing,
            style: TextStyle(
              color: color.withValues(alpha: 0.9),
              fontSize: 11,
              fontFamily: 'Courier',
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 122,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: Colors.white12,
              thumbColor: color,
              overlayColor: color.withValues(alpha: 0.16),
              trackHeight: 3,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 56,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.5,
              fontFamily: 'Courier',
            ),
          ),
        ),
      ],
    );
  }
}
