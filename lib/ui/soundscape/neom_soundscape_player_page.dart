import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/audio/neom_audio_file_saver.dart';
import '../../engine/audio/neom_loop_recorder.dart';
import '../../engine/audio/neom_soundscape_exporter.dart';
import '../../engine/neom_sine_engine.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../../utils/musical_note_helper.dart';
import 'neom_mandala_vortex_painter.dart';

/// Fullscreen sensory sanctuary player for Cyberneom's real-time hybrid
/// Mantras & Soundscapes (Binaural Drone + Vocal Formant Omming + Atmosphere +
/// Gong, Singing Bowl, Bansuri Flute & Wind Chimes).
///
/// Designed to feel warm, artistic, and hypnotic (distinct from Cámara Neom's
/// scientific cockpit), while still letting experienced users open "Adaptar"
/// to tune every sound layer and exact Hz to their taste.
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

  // Live customizable parameters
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

  // Saved mix values for quick one-tap layer mute/unmute pills
  double _savedOmmingMix = 0.65;
  double _savedAirMix = 0.35;
  double _savedInstrumentMix = 0.55;

  // Session timer (0 = infinite)
  int _timerMinutes = 0;
  int _elapsedSeconds = 0;
  Timer? _clockTimer;

  // Voice / Instrument Looper state
  final NeomLoopRecorder _loopRecorder = NeomLoopRecorder();
  bool _muteOutputWhileRecording = false;
  bool _wasPlayingBeforeRecord = false;
  int _loopCounter = 0;
  String? _looperError;
  VoidCallback? _refreshLooperSheet;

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
      // Always actively flowing — slightly deeper/slower when paused, full alive flow when playing
      final speed = _engine.isPlaying ? 1.15 : 0.65;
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

    _loopRecorder.onUpdate = () {
      _refreshLooperSheet?.call();
      if (mounted) setState(() {});
    };
    _loopRecorder.onMaxDurationReached = () {
      unawaited(_finishLoopRecording());
    };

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
    _masterVolume = _engine.volume.clamp(0.50, 0.90);
    _droneMix = preset.droneMix;
    _droneWarmth = preset.droneWarmth;
    _ommingMix = preset.ommingMix;
    _savedOmmingMix = preset.ommingMix > 0.05 ? preset.ommingMix : 0.65;
    _ommingCycleSeconds = preset.ommingCycleSeconds;
    _mantra = preset.mantra;
    _atmosphere = preset.atmosphere;
    _airMix = preset.airMix;
    _savedAirMix = preset.airMix > 0.05 ? preset.airMix : 0.35;
    _instrument = preset.instrument;
    _instrumentMix = preset.instrumentMix;
    _savedInstrumentMix =
        preset.instrumentMix > 0.05 ? preset.instrumentMix : 0.55;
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
    } else if (next.instrument != NeomInstrumentType.none) {
      _engine.soundscape.triggerInstrument(next.instrument);
    }
  }

  void _toggleQuickOmming() {
    setState(() {
      if (_ommingMix > 0.02 && _mantra != NeomMantraVoice.none) {
        _savedOmmingMix = _ommingMix;
        _ommingMix = 0.0;
      } else {
        if (_mantra == NeomMantraVoice.none) _mantra = _preset.mantra;
        if (_mantra == NeomMantraVoice.none) _mantra = NeomMantraVoice.om;
        _ommingMix = _savedOmmingMix;
      }
      _syncToEngine();
    });
  }

  void _toggleQuickAir() {
    setState(() {
      if (_airMix > 0.02 && _atmosphere != NeomAtmosphereType.none) {
        _savedAirMix = _airMix;
        _airMix = 0.0;
      } else {
        if (_atmosphere == NeomAtmosphereType.none) {
          _atmosphere = _preset.atmosphere == NeomAtmosphereType.none
              ? NeomAtmosphereType.cosmicWind
              : _preset.atmosphere;
        }
        _airMix = _savedAirMix;
      }
      _syncToEngine();
    });
  }

  void _toggleQuickInstrument() {
    setState(() {
      if (_instrumentMix > 0.02 && _instrument != NeomInstrumentType.none) {
        _savedInstrumentMix = _instrumentMix;
        _instrumentMix = 0.0;
      } else {
        if (_instrument == NeomInstrumentType.none) {
          _instrument = _preset.instrument == NeomInstrumentType.none
              ? NeomInstrumentType.tibetanGong
              : _preset.instrument;
        }
        _instrumentMix = _savedInstrumentMix;
        _engine.soundscape.triggerInstrument(_instrument);
      }
      _syncToEngine();
    });
  }

  void _openInChamber() {
    _handOffToChamber = true;
    Sint.toNamed(AppRouteConstants.generator);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clockTimer?.cancel();
    _refreshLooperSheet = null;
    unawaited(_loopRecorder.dispose());
    if (!_handOffToChamber) {
      unawaited(_engine.stop());
      _engine.soundscape.enabled = false;
    }
    super.dispose();
  }

  Future<void> _startLoopRecording() async {
    _looperError = null;
    _wasPlayingBeforeRecord = _engine.isPlaying;
    if (_muteOutputWhileRecording && _engine.isPlaying) {
      await _stopPlayback();
    }
    try {
      await _loopRecorder.start();
    } catch (e) {
      _looperError = e.toString().replaceFirst('Bad state: ', '');
      if (_muteOutputWhileRecording && _wasPlayingBeforeRecord) {
        unawaited(_startPlayback());
      }
    }
    _refreshLooperSheet?.call();
    if (mounted) setState(() {});
  }

  Future<void> _finishLoopRecording() async {
    if (!_loopRecorder.isRecording) return;
    final sample = await _loopRecorder.stopAndBuildSample();
    if (sample != null) {
      _loopCounter++;
      final locale = Sint.locale?.languageCode ?? 'es';
      final name = locale == 'es' ? 'Voz $_loopCounter' : 'Voice $_loopCounter';
      _engine.soundscape.addLoopTrack(name: name, sample: sample);
      _looperError = null;
    } else {
      final locale = Sint.locale?.languageCode ?? 'es';
      _looperError = locale == 'es'
          ? 'Grabación muy corta — mantén al menos 1 segundo.'
          : 'Recording too short — hold for at least 1 second.';
    }
    if (_wasPlayingBeforeRecord || !_engine.isPlaying) {
      unawaited(_startPlayback());
    }
    _refreshLooperSheet?.call();
    if (mounted) setState(() {});
  }

  Future<void> _importWavLoop() async {
    _looperError = null;
    try {
      final picked = await NeomLoopRecorder.pickWavSample();
      if (picked != null) {
        _engine.soundscape.addLoopTrack(
          name: picked.name,
          sample: picked.sample,
        );
        if (!_engine.isPlaying) {
          unawaited(_startPlayback());
        }
      }
    } catch (e) {
      _looperError = e.toString().replaceFirst('FormatException: ', '');
    }
    _refreshLooperSheet?.call();
    if (mounted) setState(() {});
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

  String _poeticSubtitle(String locale) {
    final parts = <String>[
      if (_mantra != NeomMantraVoice.none && _ommingMix > 0.02)
        locale == 'es' ? 'Canto ${_mantra.label}' : '${_mantra.label} Chant',
      if (_instrument != NeomInstrumentType.none && _instrumentMix > 0.02)
        _instrument.label(locale),
      if (_atmosphere != NeomAtmosphereType.none && _airMix > 0.02)
        _atmosphere.label(locale),
    ];
    if (parts.isEmpty) {
      return locale == 'es'
          ? 'Resonancia pura de fondo'
          : 'Pure ambient resonance';
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final snap = _engine.soundscape.snapshot;
    final audioSnap = _engine.audioSession;
    final primary = Color(_preset.primaryColorValue);
    final secondary = Color(_preset.secondaryColorValue);
    final glow = Color(_preset.glowColorValue);

    final activeGlyph = _mantra != NeomMantraVoice.none
        ? _mantra.glyph
        : _preset.centerGlyph;

    final omActive = _mantra != NeomMantraVoice.none && _ommingMix > 0.02;
    final airActive = _atmosphere != NeomAtmosphereType.none && _airMix > 0.02;
    final instActive =
        _instrument != NeomInstrumentType.none && _instrumentMix > 0.02;

    final activeLoopCount = _engine.soundscape.loopTracks.length;
    final reactiveBreath = snap.ommingLevel > snap.loopLevel
        ? snap.ommingLevel
        : snap.loopLevel;

    return Scaffold(
      backgroundColor: const Color(0xFF03040A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ─── Live 60 FPS Cosmic Tunnel + Reactive Sacred Mandala ───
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
                ommingLevel: _isPlaying ? reactiveBreath : 0.35,
                instrumentPulse: _isPlaying ? snap.instrumentPulse : 0.0,
                beatPhase: audioSnap.beatPhase,
              ),
              size: Size.infinite,
            ),
          ),

          // ─── Warm Non-Scientific Top Header ───
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: _hudVisible ? 1.0 : 0.0,
            child: IgnorePointer(
              ignoring: !_hudVisible,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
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
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                    shadows: [
                                      Shadow(
                                        color: glow.withValues(alpha: 0.55),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _poeticSubtitle(locale),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: glow.withValues(alpha: 0.92),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _timerChip(glow),
                          const SizedBox(width: 6),
                          _glassIconBtn(
                            key: const ValueKey('soundscape-export-button'),
                            icon: Icons.download_rounded,
                            tooltip: isEs
                                ? 'Exportar y descargar pista (hasta 60 min)'
                                : 'Export & download track (up to 60 min)',
                            onTap: () => _openExportSheet(context, locale, isEs),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Interactive one-tap sound layer toggles (no technical %)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _interactiveLayerPill(
                            icon: Icons.record_voice_over_rounded,
                            label: omActive
                                ? '${_mantra.glyph} ${_mantra.label}'
                                : 'Omming',
                            active: omActive,
                            pulsing: omActive && snap.ommingLevel > 0.14,
                            color: glow,
                            onTap: _toggleQuickOmming,
                          ),
                          _interactiveLayerPill(
                            icon: Icons.air_rounded,
                            label: airActive
                                ? _atmosphere.label(locale)
                                : (isEs ? 'Ambiente' : 'Ambience'),
                            active: airActive,
                            pulsing: airActive && _isPlaying,
                            color: Colors.cyanAccent,
                            onTap: _toggleQuickAir,
                          ),
                          _interactiveLayerPill(
                            icon: Icons.music_note_rounded,
                            label: instActive
                                ? _instrument.label(locale)
                                : (isEs ? 'Instrumento' : 'Instrument'),
                            active: instActive,
                            pulsing: instActive && snap.instrumentPulse > 0.12,
                            color: secondary,
                            onTap: _toggleQuickInstrument,
                          ),
                          if (activeLoopCount > 0 || _loopRecorder.isRecording)
                            _interactiveLayerPill(
                              icon: Icons.mic_rounded,
                              label: _loopRecorder.isRecording
                                  ? (isEs ? 'Grabando...' : 'Recording...')
                                  : (isEs
                                        ? 'Looper ($activeLoopCount)'
                                        : 'Looper ($activeLoopCount)'),
                              active: true,
                              pulsing: _loopRecorder.isRecording ||
                                  snap.loopLevel > 0.08,
                              color: _loopRecorder.isRecording
                                  ? Colors.redAccent
                                  : Colors.pinkAccent,
                              onTap: () =>
                                  _openLooperSheet(context, locale, isEs),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Bottom Sanctuary Controls & Quick Preset Strip ───
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: _hudVisible ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !_hudVisible,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    22,
                    14,
                    MediaQuery.of(context).padding.bottom + 14,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0xC803040A),
                        Color(0xF503040A),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Visual Mantra Preset Switcher Strip
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: NeomSoundscapeCatalog.all.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final item = NeomSoundscapeCatalog.all[idx];
                            final selected = item.id == _preset.id;
                            final c = Color(item.primaryColorValue);
                            final g = Color(item.glowColorValue);
                            return InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => _selectPreset(item),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  gradient: selected
                                      ? LinearGradient(
                                          colors: [
                                            c.withValues(alpha: 0.72),
                                            g.withValues(alpha: 0.32),
                                          ],
                                        )
                                      : null,
                                  color: selected
                                      ? null
                                      : Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected ? g : Colors.white12,
                                    width: selected ? 1.3 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      item.centerGlyph,
                                      style: TextStyle(
                                        color: selected ? Colors.white : g,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.getName(locale).split('·').first.trim(),
                                      style: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Colors.white70,
                                        fontSize: 12,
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
                      const SizedBox(height: 16),

                      // Primary Sensory Action Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Compact one-tap Gong / Bowl / Flute strike icon
                          _glassIconBtn(
                            icon: Icons.notifications_active_rounded,
                            tooltip: _instrument == NeomInstrumentType.none
                                ? (isEs ? 'Sonar Gong' : 'Ring Gong')
                                : (isEs
                                      ? 'Sonar ${_instrument.label(locale)}'
                                      : 'Play ${_instrument.label(locale)}'),
                            iconColor: secondary,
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
                          const SizedBox(width: 8),

                          // Voice / Sound Looper Studio Pill
                          _actionPill(
                            key: const ValueKey('soundscape-looper-button'),
                            icon: _loopRecorder.isRecording
                                ? Icons.fiber_manual_record_rounded
                                : Icons.mic_rounded,
                            label: activeLoopCount > 0
                                ? 'Looper ($activeLoopCount)'
                                : 'Looper',
                            color: _loopRecorder.isRecording
                                ? Colors.redAccent
                                : Colors.pinkAccent,
                            onTap: () =>
                                _openLooperSheet(context, locale, isEs),
                          ),
                          const SizedBox(width: 12),

                          // Central Luminous Play / Pause Orb
                          GestureDetector(
                            key: const ValueKey('soundscape-play-toggle'),
                            onTap: _togglePlayback,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.45),
                                    glow.withValues(
                                      alpha: _isPlaying ? 0.95 : 0.72,
                                    ),
                                    primary,
                                  ],
                                  stops: const [0.0, 0.45, 1.0],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: glow.withValues(
                                      alpha: _isPlaying ? 0.65 : 0.30,
                                    ),
                                    blurRadius: _isPlaying ? 26 : 12,
                                    spreadRadius: _isPlaying ? 3 : 0,
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  width: 1.8,
                                ),
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Friendly "Adaptar" Customizer Button
                          _actionPill(
                            key: const ValueKey('soundscape-mixer-button'),
                            icon: Icons.auto_fix_high_rounded,
                            label: isEs ? 'Adaptar' : 'Customize',
                            color: glow,
                            onTap: () => _openMixerSheet(context, locale, isEs),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isEs
                                ? 'Toca el mandala para modo inmersivo'
                                : 'Tap the mandala for pure immersion',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(width: 12),
                          InkWell(
                            onTap: _openInChamber,
                            child: Text(
                              isEs ? 'Cámara Neom →' : 'Neom Chamber →',
                              style: TextStyle(
                                color: glow.withValues(alpha: 0.88),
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
    Key? key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return Material(
      key: key,
      color: Colors.black.withValues(alpha: 0.44),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: iconColor, size: 22),
        onPressed: onTap,
      ),
    );
  }

  Widget _timerChip(Color glow) {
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
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.48),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: glow.withValues(alpha: 0.42)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timelapse_rounded, color: glow, size: 15),
            const SizedBox(width: 5),
            Text(
              _timerMinutes == 0 ? '∞ ${_formatElapsed()}' : _formatElapsed(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _interactiveLayerPill({
    required IconData icon,
    required String label,
    required bool active,
    required bool pulsing,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: active
                ? color.withValues(alpha: pulsing ? 0.34 : 0.18)
                : Colors.black.withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active
                  ? color.withValues(alpha: pulsing ? 0.95 : 0.55)
                  : Colors.white12,
            ),
            boxShadow: pulsing
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13.5,
                color: active ? color : Colors.white38,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white54,
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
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
      color: Colors.black.withValues(alpha: 0.50),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withValues(alpha: 0.50)),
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
  //  FRIENDLY "ADAPTAR A TU GUSTO" CUSTOMIZER SHEET
  // ═══════════════════════════════════════════════════════════

  void _openMixerSheet(BuildContext context, String locale, bool isEs) {
    final glow = Color(_preset.glowColorValue);
    final primary = Color(_preset.primaryColorValue);
    final secondary = Color(_preset.secondaryColorValue);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xF60B0D1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.auto_fix_high_rounded, color: glow, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEs ? 'Adapta tu experiencia' : 'Customize your sanctuary',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEs
                          ? 'Combina a tu gusto la voz Omming, el ambiente natural, los instrumentos y el tono de fondo.'
                          : 'Shape the Omming voice, natural ambience, instruments, and background tone to your taste.',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ─── 1. VOZ OMMING / MANTRA ───
                    _sectionTitle(
                      isEs ? 'Voz Omming & Mantra' : 'Omming Voice & Mantra',
                      Icons.record_voice_over_rounded,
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
                                ? (isEs ? 'Silencio' : 'Off')
                                : '${m.glyph} ${m.label}',
                            style: const TextStyle(fontSize: 12),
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
                      label: isEs ? 'Presencia vocal' : 'Voice level',
                      valueText: '${(_ommingMix * 100).round()}%',
                      value: _ommingMix,
                      min: 0.0,
                      max: 1.0,
                      color: glow,
                      onChanged: (v) => update(() => _ommingMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Ritmo de canto' : 'Chant breath',
                      valueText: '${_ommingCycleSeconds.toStringAsFixed(0)} s',
                      value: _ommingCycleSeconds.clamp(6.0, 18.0),
                      min: 6.0,
                      max: 18.0,
                      color: glow,
                      onChanged: (v) => update(() => _ommingCycleSeconds = v),
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 2. AMBIENTE / AIRE ───
                    _sectionTitle(
                      isEs ? 'Ambiente & Aire' : 'Natural & Cosmic Ambience',
                      Icons.air_rounded,
                      Colors.cyanAccent,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: NeomAtmosphereType.values.map((a) {
                        final selected = _atmosphere == a;
                        return ChoiceChip(
                          label: Text(
                            a.label(locale),
                            style: const TextStyle(fontSize: 12),
                          ),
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
                      label: isEs ? 'Intensidad' : 'Intensity',
                      valueText: '${(_airMix * 100).round()}%',
                      value: _airMix,
                      min: 0.0,
                      max: 1.0,
                      color: Colors.cyanAccent,
                      onChanged: (v) => update(() => _airMix = v),
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 3. INSTRUMENTOS (GONG, CUENCO, FLAUTA, CAMPANAS) ───
                    _sectionTitle(
                      isEs
                          ? 'Instrumentos (Gong, Cuenco, Flauta)'
                          : 'Instruments (Gong, Bowl, Flute)',
                      Icons.music_note_rounded,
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
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: selected,
                          selectedColor: secondary.withValues(alpha: 0.28),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) {
                            update(() => _instrument = inst);
                            if (inst != NeomInstrumentType.none &&
                                _engine.isPlaying) {
                              _engine.soundscape.triggerInstrument(inst);
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Volumen' : 'Level',
                      valueText: '${(_instrumentMix * 100).round()}%',
                      value: _instrumentMix,
                      min: 0.0,
                      max: 1.0,
                      color: secondary,
                      onChanged: (v) => update(() => _instrumentMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Cada cuánto suena' : 'Spacing',
                      valueText: '${_instrumentIntervalSeconds.round()} s',
                      value: _instrumentIntervalSeconds.clamp(6.0, 30.0),
                      min: 6.0,
                      max: 30.0,
                      color: secondary,
                      onChanged: (v) =>
                          update(() => _instrumentIntervalSeconds = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              if (_instrument != NeomInstrumentType.none) {
                                _engine.soundscape
                                    .triggerInstrument(_instrument);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: secondary,
                              side: BorderSide(
                                color: secondary.withValues(alpha: 0.55),
                              ),
                            ),
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                              size: 18,
                            ),
                            label: Text(isEs ? 'Escuchar ahora' : 'Play now'),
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
                            label: Text(
                              isEs ? 'Cámara Neom' : 'Neom Chamber',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 24),

                    // ─── 4. TONO DE FONDO + VOLUMEN GENERAL ───
                    _sectionTitle(
                      isEs ? 'Tono de Fondo & Calidez' : 'Background Tone & Warmth',
                      Icons.waves_rounded,
                      primary,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: const [
                        (136.10, 'OM · 136 Hz'),
                        (174.0, 'Calma · 174'),
                        (194.18, 'Raíz · 194'),
                        (221.23, 'Ajna · 221'),
                        (432.0, 'Armonía · 432'),
                        (528.0, 'Corazón · 528'),
                      ].map((entry) {
                        final selected = (_carrierHz - entry.$1).abs() < 0.8;
                        return ChoiceChip(
                          label: Text(
                            entry.$2,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selected,
                          selectedColor: primary.withValues(alpha: 0.36),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: (_) => update(() => _carrierHz = entry.$1),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Tono de fondo' : 'Background tone',
                      valueText: '${(_droneMix * 100).round()}%',
                      value: _droneMix,
                      min: 0.0,
                      max: 1.0,
                      color: primary,
                      onChanged: (v) => update(() => _droneMix = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Calidez envolvente' : 'Warmth',
                      valueText: '${(_droneWarmth * 100).round()}%',
                      value: _droneWarmth,
                      min: 0.0,
                      max: 1.0,
                      color: primary,
                      onChanged: (v) => update(() => _droneWarmth = v),
                    ),
                    _sliderRow(
                      label: isEs ? 'Volumen general' : 'Master volume',
                      valueText: '${(_masterVolume * 100).round()}%',
                      value: _masterVolume,
                      min: 0.1,
                      max: 1.0,
                      color: Colors.white,
                      onChanged: (v) => update(() => _masterVolume = v),
                    ),

                    const SizedBox(height: 8),
                    // Optional Fine Frequency Tuning for users who know Cámara Neom
                    Theme(
                      data: Theme.of(ctx).copyWith(
                        dividerColor: Colors.transparent,
                      ),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        iconColor: glow,
                        collapsedIconColor: Colors.white54,
                        title: Text(
                          isEs
                              ? 'Ajuste preciso en Hz (opcional)'
                              : 'Fine frequency tuning in Hz (optional)',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${_carrierHz.toStringAsFixed(1)} Hz${note != null ? ' · ${note.bilingualLabel}' : ''} · Δ ${_binauralBeatHz.toStringAsFixed(1)} Hz',
                          style: TextStyle(
                            color: glow.withValues(alpha: 0.8),
                            fontSize: 11.5,
                          ),
                        ),
                        children: [
                          _sliderRow(
                            label: isEs ? 'Portadora (Hz)' : 'Carrier (Hz)',
                            valueText: '${_carrierHz.toStringAsFixed(1)} Hz',
                            value: _carrierHz.clamp(60.0, 600.0),
                            min: 60.0,
                            max: 600.0,
                            color: glow,
                            onChanged: (v) => update(() => _carrierHz = v),
                          ),
                          _sliderRow(
                            label: isEs ? 'Pulso binaural (Δ)' : 'Binaural beat (Δ)',
                            valueText: '${_binauralBeatHz.toStringAsFixed(1)} Hz',
                            value: _binauralBeatHz.clamp(0.0, 40.0),
                            min: 0.0,
                            max: 40.0,
                            color: glow,
                            onChanged: (v) => update(() => _binauralBeatHz = v),
                          ),
                        ],
                      ),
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

  Widget _sectionTitle(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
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
          width: 54,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  VOICE & INSTRUMENT LOOPER STUDIO SHEET
  // ═══════════════════════════════════════════════════════════

  void _openLooperSheet(BuildContext context, String locale, bool isEs) {
    final glow = Color(_preset.glowColorValue);
    final secondary = Color(_preset.secondaryColorValue);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xF60B0D1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            _refreshLooperSheet = () {
              if (ctx.mounted) setSheetState(() {});
            };

            final isRec = _loopRecorder.isRecording;
            final tracks = _engine.soundscape.loopTracks;
            final waveform = _loopRecorder.waveform;
            final recSec = _loopRecorder.recordedSeconds;

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.48,
              maxChildSize: 0.90,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          Icons.mic_rounded,
                          color: isRec ? Colors.redAccent : Colors.pinkAccent,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEs
                                ? 'Looper de Voces & Sonidos'
                                : 'Voice & Sound Looper',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${tracks.length}/${NeomSoundscapeEngine.maxLoopTracks}',
                          style: TextStyle(
                            color: glow,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEs
                          ? 'Graba tu propia voz (OM, mantras, afirmaciones) o un instrumento real: se fundirá sin cortes en tu pista viva y se incluirá al exportar.'
                          : 'Record your own voice (OM, mantras, affirmations) or acoustic instrument: it crossfades seamlessly into the live track and exports with it.',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Recording Deck Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: (isRec ? Colors.redAccent : Colors.pinkAccent)
                            .withValues(alpha: 0.12),
                        border: Border.all(
                          color: (isRec ? Colors.redAccent : Colors.pinkAccent)
                              .withValues(alpha: isRec ? 0.85 : 0.35),
                        ),
                      ),
                      child: Column(
                        children: [
                          if (isRec) ...[
                            SizedBox(
                              height: 36,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: List.generate(24, (idx) {
                                  final v = idx < waveform.length
                                      ? waveform[waveform.length - 1 - idx]
                                      : 0.08;
                                  return Container(
                                    width: 4,
                                    height: (6 + v * 28).clamp(6.0, 34.0),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${recSec.toStringAsFixed(1)} s / ${NeomLoopRecorder.maxLoopSeconds.toInt()} s',
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: FilledButton.icon(
                                  key: const ValueKey('looper-record-btn'),
                                  onPressed: isRec
                                      ? () => unawaited(_finishLoopRecording())
                                      : () => unawaited(_startLoopRecording()),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isRec
                                        ? Colors.redAccent
                                        : Colors.pinkAccent,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  icon: Icon(
                                    isRec
                                        ? Icons.stop_rounded
                                        : Icons.fiber_manual_record_rounded,
                                    size: 20,
                                  ),
                                  label: Text(
                                    isRec
                                        ? (isEs
                                              ? 'Detener y crear loop'
                                              : 'Stop & loop')
                                        : (isEs
                                              ? 'Grabar voz / sonido'
                                              : 'Record voice / sound'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isRec
                                      ? null
                                      : () => unawaited(_importWavLoop()),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: glow,
                                    side: BorderSide(
                                      color: glow.withValues(alpha: 0.45),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.audio_file_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('.WAV'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isEs
                                      ? 'Silenciar fondo al grabar (sin audífonos)'
                                      : 'Mute background while recording (no headphones)',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              Switch.adaptive(
                                activeThumbColor: glow,
                                value: _muteOutputWhileRecording,
                                onChanged: (v) {
                                  setState(() => _muteOutputWhileRecording = v);
                                  setSheetState(() {});
                                },
                              ),
                            ],
                          ),
                          if (_looperError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _looperError!,
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (tracks.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sliderRow(
                        label: isEs ? 'Volumen Looper' : 'Looper master',
                        valueText:
                            '${(_engine.soundscape.loopMix * 100).round()}%',
                        value: _engine.soundscape.loopMix,
                        min: 0.0,
                        max: 1.0,
                        color: Colors.pinkAccent,
                        onChanged: (v) {
                          setState(() => _engine.soundscape.loopMix = v);
                          setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 10),
                      ...tracks.map((track) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: track.muted
                                  ? Colors.white12
                                  : Colors.pinkAccent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    track.muted
                                        ? Icons.volume_off_rounded
                                        : Icons.graphic_eq_rounded,
                                    color: track.muted
                                        ? Colors.white38
                                        : Colors.pinkAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${track.name} · ${track.durationSeconds.toStringAsFixed(1)}s',
                                      style: TextStyle(
                                        color: track.muted
                                            ? Colors.white54
                                            : Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: track.muted
                                        ? (isEs ? 'Activar' : 'Unmute')
                                        : (isEs ? 'Silenciar' : 'Mute'),
                                    icon: Icon(
                                      track.muted
                                          ? Icons.play_arrow_rounded
                                          : Icons.pause_rounded,
                                      color: glow,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() => track.muted = !track.muted);
                                      setSheetState(() {});
                                    },
                                  ),
                                  IconButton(
                                    tooltip: isEs ? 'Eliminar' : 'Delete',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.white54,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _engine.soundscape
                                            .removeLoopTrack(track.id);
                                      });
                                      setSheetState(() {});
                                    },
                                  ),
                                ],
                              ),
                              _sliderRow(
                                label: isEs ? 'Nivel' : 'Volume',
                                valueText: '${(track.volume * 100).round()}%',
                                value: track.volume,
                                min: 0.0,
                                max: 1.0,
                                color: Colors.pinkAccent,
                                onChanged: (v) {
                                  setState(() => track.volume = v);
                                  setSheetState(() {});
                                },
                              ),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  for (final (spd, lbl) in [
                                    (0.75, isEs ? '0.75× Profundo' : '0.75× Deep'),
                                    (1.0, isEs ? '1.0× Natural' : '1.0× Natural'),
                                    (1.25, isEs ? '1.25× Etéreo' : '1.25× Airy'),
                                  ])
                                    ChoiceChip(
                                      label: Text(
                                        lbl,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      selected: (track.speed - spd).abs() < 0.05,
                                      selectedColor:
                                          glow.withValues(alpha: 0.28),
                                      backgroundColor: Colors.white10,
                                      labelStyle: const TextStyle(
                                        color: Colors.white,
                                      ),
                                      onSelected: (_) {
                                        setState(() => track.speed = spd);
                                        setSheetState(() {});
                                      },
                                    ),
                                  FilterChip(
                                    label: Text(
                                      isEs ? 'Eco templo' : 'Temple echo',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    selected: track.reverbSend,
                                    selectedColor:
                                        secondary.withValues(alpha: 0.28),
                                    backgroundColor: Colors.white10,
                                    labelStyle: const TextStyle(
                                      color: Colors.white,
                                    ),
                                    onSelected: (v) {
                                      setState(() => track.reverbSend = v);
                                      setSheetState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      const SizedBox(height: 18),
                      Center(
                        child: Text(
                          isEs
                              ? 'Aún no hay capas grabadas. Toca "Grabar voz / sonido" y canta un OM o frase suave.'
                              : 'No loops recorded yet. Tap "Record voice / sound" to hum an OM or gentle phrase.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    ).whenComplete(() {
      _refreshLooperSheet = null;
    });
  }

  // ═══════════════════════════════════════════════════════════
  //  OFFLINE TRACK EXPORT & DOWNLOAD SHEET (1 – 60 MINUTES)
  // ═══════════════════════════════════════════════════════════

  void _openExportSheet(BuildContext context, String locale, bool isEs) {
    final glow = Color(_preset.glowColorValue);
    final primary = Color(_preset.primaryColorValue);
    final secondary = Color(_preset.secondaryColorValue);

    int durationMinutes = 10;
    NeomExportQuality quality = NeomExportQuality.standard;
    bool exporting = false;
    double progress = 0.0;
    NeomExportCancelToken? cancelToken;
    NeomAudioExportResult? completed;
    String? exportError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xF60B0D1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final estMb = quality.estimateMegabytes(durationMinutes);
            final loopCount = _engine.soundscape.loopTracks
                .where((t) => !t.muted)
                .length;

            Future<void> runExport() async {
              final token = NeomExportCancelToken();
              setSheetState(() {
                exporting = true;
                progress = 0.0;
                cancelToken = token;
                completed = null;
                exportError = null;
              });
              try {
                // Ensure bundled WAV assets are loaded before rendering
                await _engine.soundscape.ensureDefaultAssetsLoaded();
                final config = NeomSoundscapeExportConfig(
                  title: _preset.getName(locale),
                  durationMinutes: durationMinutes,
                  quality: quality,
                  carrierHz: _carrierHz,
                  binauralBeatHz: _binauralBeatHz,
                  masterVolume: _masterVolume,
                );
                final result = await NeomSoundscapeExporter.exportWav(
                  sourceSoundscape: _engine.soundscape,
                  config: config,
                  cancelToken: token,
                  onProgress: (p) {
                    if (ctx.mounted) {
                      setSheetState(() => progress = p);
                    }
                  },
                );
                if (ctx.mounted) {
                  setSheetState(() {
                    exporting = false;
                    completed = result;
                  });
                }
              } catch (e) {
                if (ctx.mounted) {
                  setSheetState(() {
                    exporting = false;
                    exportError = e.toString();
                  });
                }
              }
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.48,
              maxChildSize: 0.90,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.download_rounded, color: glow, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEs
                                ? 'Exportar y Descargar Pista'
                                : 'Export & Download Track',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEs
                          ? 'Genera tu propia pista de audio en estéreo (1 a 60 min) con la mezcla actual, incluyendo tus voces del Looper, con entrada y salida suaves.'
                          : 'Generate your custom stereo audio track (1 to 60 min) with the current live mix and voice loops, mastered with smooth fade-in and fade-out.',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Current mix summary card
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: primary.withValues(alpha: 0.18),
                        border: Border.all(color: glow.withValues(alpha: 0.32)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _preset.getName(locale),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_poeticSubtitle(locale)}${loopCount > 0 ? (isEs ? ' · $loopCount loop(s) de voz' : ' · $loopCount voice loop(s)') : ''}',
                            style: TextStyle(
                              color: glow.withValues(alpha: 0.92),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Duration chips & 1..60 min slider
                    _sectionTitle(
                      isEs
                          ? 'Duración deseada (máximo 60 min)'
                          : 'Track duration (up to 60 min)',
                      Icons.timelapse_rounded,
                      glow,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: const [5, 10, 15, 30, 45, 60].map((m) {
                        final selected = durationMinutes == m;
                        return ChoiceChip(
                          label: Text('$m min', style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          selectedColor: glow.withValues(alpha: 0.30),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                          ),
                          onSelected: exporting
                              ? null
                              : (_) => setSheetState(() => durationMinutes = m),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 6),
                    _sliderRow(
                      label: isEs ? 'Minutos exactos' : 'Exact minutes',
                      valueText: '$durationMinutes min',
                      value: durationMinutes.toDouble(),
                      min: NeomSoundscapeExportConfig.minMinutes.toDouble(),
                      max: NeomSoundscapeExportConfig.maxMinutes.toDouble(),
                      color: glow,
                      onChanged: exporting
                          ? (_) {}
                          : (v) => setSheetState(
                              () => durationMinutes = v.round().clamp(1, 60),
                            ),
                    ),
                    const SizedBox(height: 10),

                    // Quality selector
                    _sectionTitle(
                      isEs ? 'Calidad de audio (.WAV estéreo)' : 'Audio quality (.WAV stereo)',
                      Icons.high_quality_rounded,
                      secondary,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: Text(
                            isEs
                                ? 'Estándar 22 kHz (Recomendado · Ligero)'
                                : 'Standard 22 kHz (Recommended · Fast)',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: quality == NeomExportQuality.standard,
                          selectedColor: secondary.withValues(alpha: 0.28),
                          backgroundColor: Colors.white10,
                          labelStyle: const TextStyle(color: Colors.white),
                          onSelected: exporting
                              ? null
                              : (_) => setSheetState(
                                  () => quality = NeomExportQuality.standard,
                                ),
                        ),
                        ChoiceChip(
                          label: Text(
                            isEs ? 'Estudio 44.1 kHz (CD)' : 'Studio 44.1 kHz (CD)',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: quality == NeomExportQuality.studio,
                          selectedColor: secondary.withValues(alpha: 0.28),
                          backgroundColor: Colors.white10,
                          labelStyle: const TextStyle(color: Colors.white),
                          onSelected: exporting
                              ? null
                              : (_) => setSheetState(
                                  () => quality = NeomExportQuality.studio,
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isEs
                          ? 'Tamaño estimado: ~${estMb.toStringAsFixed(1)} MB · Estéreo 16-bit · Fade-in 3s / Fade-out 5s'
                          : 'Estimated size: ~${estMb.toStringAsFixed(1)} MB · Stereo 16-bit · 3s fade-in / 5s fade-out',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (exporting) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          color: glow,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEs
                                  ? 'Generando pista... ${(progress * 100).round()}%'
                                  : 'Rendering track... ${(progress * 100).round()}%',
                              style: TextStyle(
                                color: glow,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => cancelToken?.cancel(),
                            child: Text(
                              isEs ? 'Cancelar' : 'Cancel',
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      FilledButton.icon(
                        key: const ValueKey('soundscape-start-export-btn'),
                        onPressed: () => unawaited(runExport()),
                        style: FilledButton.styleFrom(
                          backgroundColor: glow,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.download_for_offline_rounded),
                        label: Text(
                          isEs
                              ? 'Generar y Descargar ($durationMinutes min · .wav)'
                              : 'Generate & Download ($durationMinutes min · .wav)',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],

                    if (completed != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.greenAccent.withValues(alpha: 0.14),
                          border: Border.all(
                            color: Colors.greenAccent.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Colors.greenAccent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                completed!.downloadedInBrowser
                                    ? (isEs
                                          ? '¡Pista descargada! (${completed!.fileName} · ${(completed!.totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB)'
                                          : 'Track downloaded! (${completed!.fileName} · ${(completed!.totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB)')
                                    : (isEs
                                          ? '¡Pista guardada en ${completed!.savedPath ?? completed!.fileName}!'
                                          : 'Track saved to ${completed!.savedPath ?? completed!.fileName}!'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (exportError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        exportError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    ).whenComplete(() {
      cancelToken?.cancel();
    });
  }
}
