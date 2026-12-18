import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../../utils/musical_note_helper.dart';
import 'neom_soundscape_visual_registry.dart';

/// Selected strip inside the GigLab-inspired Soundscape Mixer console.
enum SoundscapeMixerChannel { omming, ambience, instrument, drone, pan }

/// Compact GigLab-inspired console mixer for "Adapta tu experiencia".
///
/// Mirrors GigLab's (`neom_daw`) vertical channel-strip architecture:
/// simultaneous vertical faders for Omming, Ambiente, Sonido, Fondo Hz, and
/// Master/Paneo with per-channel Mute (`M`), Solo (`S`), and live level bars,
/// paired with a compact contextual inspector right below the console.
class NeomSoundscapeMixerSheet extends StatefulWidget {
  final NeomSoundscapePreset preset;
  final NeomSoundscapeEngine soundscape;
  final String locale;
  final bool isEs;
  final bool isPlaying;
  final double timeSeconds;
  final NeomAmbientVisualMode visualMode;

  final double carrierHz;
  final double binauralBeatHz;
  final double masterVolume;
  final double droneMix;
  final double ommingMix;
  final double ommingCycleSeconds;
  final NeomMantraVoice mantra;
  final NeomAtmosphereType atmosphere;
  final double airMix;
  final NeomInstrumentType instrument;
  final double instrumentMix;
  final double instrumentIntervalSeconds;
  final NeomSpatialMode spatialMode;
  final double spatialIntensity;
  final double orbitSpeed;
  final bool breathEnabled;
  final double breathRpm;
  final bool overlayMandalaAura;

  final ValueChanged<double> onCarrierHzChanged;
  final ValueChanged<double> onBinauralBeatChanged;
  final ValueChanged<double> onMasterVolumeChanged;
  final ValueChanged<double> onDroneMixChanged;
  final ValueChanged<double> onOmmingMixChanged;
  final ValueChanged<double> onOmmingCycleChanged;
  final ValueChanged<NeomMantraVoice> onMantraChanged;
  final ValueChanged<NeomAtmosphereType> onAtmosphereChanged;
  final ValueChanged<double> onAirMixChanged;
  final ValueChanged<NeomInstrumentType> onInstrumentChanged;
  final ValueChanged<double> onInstrumentMixChanged;
  final ValueChanged<double> onInstrumentIntervalChanged;
  final VoidCallback onTriggerInstrument;
  final ValueChanged<NeomSpatialMode> onSpatialModeChanged;
  final ValueChanged<double> onSpatialIntensityChanged;
  final ValueChanged<double> onOrbitSpeedChanged;
  final ValueChanged<bool> onBreathEnabledChanged;
  final ValueChanged<double> onBreathRpmChanged;
  final ValueChanged<bool> onOverlayMandalaAuraChanged;
  final VoidCallback onApplySuggested;
  final VoidCallback onOpenInChamber;

  const NeomSoundscapeMixerSheet({
    super.key,
    required this.preset,
    required this.soundscape,
    required this.locale,
    required this.isEs,
    required this.isPlaying,
    required this.timeSeconds,
    required this.visualMode,
    required this.carrierHz,
    required this.binauralBeatHz,
    required this.masterVolume,
    required this.droneMix,
    required this.ommingMix,
    required this.ommingCycleSeconds,
    required this.mantra,
    required this.atmosphere,
    required this.airMix,
    required this.instrument,
    required this.instrumentMix,
    required this.instrumentIntervalSeconds,
    required this.spatialMode,
    required this.spatialIntensity,
    required this.orbitSpeed,
    required this.breathEnabled,
    required this.breathRpm,
    required this.overlayMandalaAura,
    required this.onCarrierHzChanged,
    required this.onBinauralBeatChanged,
    required this.onMasterVolumeChanged,
    required this.onDroneMixChanged,
    required this.onOmmingMixChanged,
    required this.onOmmingCycleChanged,
    required this.onMantraChanged,
    required this.onAtmosphereChanged,
    required this.onAirMixChanged,
    required this.onInstrumentChanged,
    required this.onInstrumentMixChanged,
    required this.onInstrumentIntervalChanged,
    required this.onTriggerInstrument,
    required this.onSpatialModeChanged,
    required this.onSpatialIntensityChanged,
    required this.onOrbitSpeedChanged,
    required this.onBreathEnabledChanged,
    required this.onBreathRpmChanged,
    required this.onOverlayMandalaAuraChanged,
    required this.onApplySuggested,
    required this.onOpenInChamber,
  });

  @override
  State<NeomSoundscapeMixerSheet> createState() =>
      _NeomSoundscapeMixerSheetState();
}

class _NeomSoundscapeMixerSheetState extends State<NeomSoundscapeMixerSheet> {
  SoundscapeMixerChannel _selected = SoundscapeMixerChannel.omming;

  // Local mirror values for instant 60 fps fader responsiveness inside the sheet
  late double _carrierHz;
  late double _binauralBeatHz;
  late double _masterVolume;
  late double _droneMix;
  late double _ommingMix;
  late double _ommingCycleSeconds;
  late NeomMantraVoice _mantra;
  late NeomAtmosphereType _atmosphere;
  late double _airMix;
  late NeomInstrumentType _instrument;
  late double _instrumentMix;
  late double _instrumentIntervalSeconds;
  late NeomSpatialMode _spatialMode;
  late double _spatialIntensity;
  late double _orbitSpeed;
  late bool _breathEnabled;
  late double _breathRpm;
  late bool _overlayMandalaAura;

  // Pre-mute / pre-solo saved levels (GigLab M/S behavior)
  double _savedOmming = 0.65;
  double _savedAir = 0.35;
  double _savedInstrument = 0.55;
  double _savedDrone = 0.72;
  SoundscapeMixerChannel? _soloChannel;
  Map<SoundscapeMixerChannel, double>? _preSoloLevels;

  @override
  void initState() {
    super.initState();
    _carrierHz = widget.carrierHz;
    _binauralBeatHz = widget.binauralBeatHz;
    _masterVolume = widget.masterVolume;
    _droneMix = widget.droneMix;
    _ommingMix = widget.ommingMix;
    _ommingCycleSeconds = widget.ommingCycleSeconds;
    _mantra = widget.mantra;
    _atmosphere = widget.atmosphere;
    _airMix = widget.airMix;
    _instrument = widget.instrument;
    _instrumentMix = widget.instrumentMix;
    _instrumentIntervalSeconds = widget.instrumentIntervalSeconds;
    _spatialMode = widget.spatialMode;
    _spatialIntensity = widget.spatialIntensity;
    _orbitSpeed = widget.orbitSpeed;
    _breathEnabled = widget.breathEnabled;
    _breathRpm = widget.breathRpm;
    _overlayMandalaAura = widget.overlayMandalaAura;

    if (_ommingMix > 0.05) _savedOmming = _ommingMix;
    if (_airMix > 0.05) _savedAir = _airMix;
    if (_instrumentMix > 0.05) _savedInstrument = _instrumentMix;
    if (_droneMix > 0.05) _savedDrone = _droneMix;
  }

  double _levelFor(SoundscapeMixerChannel ch) => switch (ch) {
    SoundscapeMixerChannel.omming => _ommingMix,
    SoundscapeMixerChannel.ambience => _airMix,
    SoundscapeMixerChannel.instrument => _instrumentMix,
    SoundscapeMixerChannel.drone => _droneMix,
    SoundscapeMixerChannel.pan => _masterVolume,
  };

  void _setChannelLevel(SoundscapeMixerChannel ch, double val) {
    final v = val.clamp(0.0, 1.0);
    setState(() {
      switch (ch) {
        case SoundscapeMixerChannel.omming:
          _ommingMix = v;
          if (v > 0.05) _savedOmming = v;
          if (v > 0.02 && _mantra == NeomMantraVoice.none) {
            _mantra = widget.preset.mantra == NeomMantraVoice.none
                ? NeomMantraVoice.om
                : widget.preset.mantra;
            widget.onMantraChanged(_mantra);
          }
          widget.onOmmingMixChanged(v);
        case SoundscapeMixerChannel.ambience:
          _airMix = v;
          if (v > 0.05) _savedAir = v;
          if (v > 0.02 && _atmosphere == NeomAtmosphereType.none) {
            _atmosphere = widget.preset.atmosphere == NeomAtmosphereType.none
                ? NeomAtmosphereType.cosmicWind
                : widget.preset.atmosphere;
            widget.onAtmosphereChanged(_atmosphere);
          }
          widget.onAirMixChanged(v);
        case SoundscapeMixerChannel.instrument:
          _instrumentMix = v;
          if (v > 0.05) _savedInstrument = v;
          if (v > 0.02 && _instrument == NeomInstrumentType.none) {
            _instrument = widget.preset.instrument == NeomInstrumentType.none
                ? NeomInstrumentType.tibetanGong
                : widget.preset.instrument;
            widget.onInstrumentChanged(_instrument);
          }
          widget.onInstrumentMixChanged(v);
        case SoundscapeMixerChannel.drone:
          _droneMix = v;
          if (v > 0.05) _savedDrone = v;
          widget.onDroneMixChanged(v);
        case SoundscapeMixerChannel.pan:
          _masterVolume = v.clamp(0.1, 1.0);
          widget.onMasterVolumeChanged(_masterVolume);
      }
    });
  }

  void _toggleMute(SoundscapeMixerChannel ch) {
    if (_soloChannel != null) {
      _soloChannel = null;
      _preSoloLevels = null;
    }
    final current = _levelFor(ch);
    if (current > 0.02) {
      _setChannelLevel(ch, 0.0);
    } else {
      final restore = switch (ch) {
        SoundscapeMixerChannel.omming => _savedOmming,
        SoundscapeMixerChannel.ambience => _savedAir,
        SoundscapeMixerChannel.instrument => _savedInstrument,
        SoundscapeMixerChannel.drone => _savedDrone,
        SoundscapeMixerChannel.pan => 0.72,
      };
      _setChannelLevel(ch, restore);
    }
  }

  void _toggleSolo(SoundscapeMixerChannel ch) {
    const mixable = [
      SoundscapeMixerChannel.omming,
      SoundscapeMixerChannel.ambience,
      SoundscapeMixerChannel.instrument,
      SoundscapeMixerChannel.drone,
    ];
    if (_soloChannel == ch) {
      final prev = _preSoloLevels;
      _soloChannel = null;
      _preSoloLevels = null;
      if (prev != null) {
        for (final c in mixable) {
          _setChannelLevel(c, prev[c] ?? _levelFor(c));
        }
      }
      return;
    }
    _preSoloLevels ??= {for (final c in mixable) c: _levelFor(c)};
    _soloChannel = ch;
    for (final c in mixable) {
      if (c == ch) {
        final target = _levelFor(c) > 0.05
            ? _levelFor(c)
            : (_preSoloLevels?[c] ?? 0.65).clamp(0.35, 1.0);
        _setChannelLevel(c, target);
      } else {
        _setChannelLevel(c, 0.0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final glow = Color(widget.preset.glowColorValue);
    final primary = Color(widget.preset.primaryColorValue);
    final secondary = Color(widget.preset.secondaryColorValue);
    final isEs = widget.isEs;
    final snap = widget.soundscape.snapshot;
    final maxH = MediaQuery.sizeOf(context).height * 0.64;

    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        gradient: RadialGradient(
          center: Alignment(0.5, -0.8),
          radius: 1.5,
          colors: [
            Color(0xF81A1032), // GigLab deep purple radial highlight
            Color(0xF80D0F1D),
            Color(0xFA070812),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // GigLab-inspired Console Header
                Row(
                  children: [
                    Icon(Icons.tune_rounded, color: glow, size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              isEs
                                  ? 'Mixer · Adapta tu experiencia'
                                  : 'Mixer · Customize sanctuary',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: widget.isPlaying
                                  ? Colors.cyanAccent
                                  : Colors.white30,
                              shape: BoxShape.circle,
                              boxShadow: widget.isPlaying
                                  ? [
                                      BoxShadow(
                                        color: Colors.cyanAccent
                                            .withValues(alpha: 0.65),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onOpenInChamber();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: glow,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.graphic_eq, size: 15),
                      label: Text(
                        isEs ? 'Cámara' : 'Chamber',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // ─── GigLab-style Vertical Channel Strip Console ───
                Container(
                  key: const ValueKey('soundscape-giglab-mixer-console'),
                  height: 204,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.34),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildChannelStrip(
                          channel: SoundscapeMixerChannel.omming,
                          label: _mantra == NeomMantraVoice.none
                              ? 'Omming'
                              : '${_mantra.glyph} ${_mantra.label}',
                          shortHeader: 'OM',
                          color: glow,
                          value: _ommingMix,
                          liveLevel: widget.isPlaying ? snap.ommingLevel : 0.0,
                          muted: _ommingMix <= 0.02 ||
                              _mantra == NeomMantraVoice.none,
                          soloed: _soloChannel == SoundscapeMixerChannel.omming,
                        ),
                        _buildChannelStrip(
                          channel: SoundscapeMixerChannel.ambience,
                          label: isEs ? 'Ambiente' : 'Ambience',
                          shortHeader: isEs ? 'AIRE' : 'AIR',
                          color: Colors.cyanAccent,
                          value: _airMix,
                          liveLevel:
                              widget.isPlaying && _airMix > 0.02 ? _airMix * 0.65 : 0.0,
                          muted: _airMix <= 0.02 ||
                              _atmosphere == NeomAtmosphereType.none,
                          soloed:
                              _soloChannel == SoundscapeMixerChannel.ambience,
                        ),
                        _buildChannelStrip(
                          channel: SoundscapeMixerChannel.instrument,
                          label: isEs ? 'Sonido' : 'Sound',
                          shortHeader: isEs ? 'INST' : 'INST',
                          color: secondary,
                          value: _instrumentMix,
                          liveLevel:
                              widget.isPlaying ? snap.instrumentPulse : 0.0,
                          muted: _instrumentMix <= 0.02 ||
                              _instrument == NeomInstrumentType.none,
                          soloed:
                              _soloChannel == SoundscapeMixerChannel.instrument,
                          topActionIcon: Icons.notifications_active_rounded,
                          onTopAction: widget.onTriggerInstrument,
                        ),
                        _buildChannelStrip(
                          channel: SoundscapeMixerChannel.drone,
                          label: 'Hz',
                          shortHeader: '${_carrierHz.round()}Hz',
                          color: primary,
                          value: _droneMix,
                          liveLevel: widget.isPlaying ? _droneMix * 0.72 : 0.0,
                          muted: _droneMix <= 0.02,
                          soloed: _soloChannel == SoundscapeMixerChannel.drone,
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          color: Colors.white12,
                        ),
                        _buildMasterPanStrip(
                          glow: glow,
                          isEs: isEs,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // ─── Compact Contextual Channel Inspector ───
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.045),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: _buildChannelInspector(
                    glow: glow,
                    primary: primary,
                    secondary: secondary,
                    isEs: isEs,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChannelStrip({
    required SoundscapeMixerChannel channel,
    required String label,
    required String shortHeader,
    required Color color,
    required double value,
    required double liveLevel,
    required bool muted,
    required bool soloed,
    IconData? topActionIcon,
    VoidCallback? onTopAction,
  }) {
    final selected = _selected == channel;
    return GestureDetector(
      key: ValueKey('mixer-strip-${channel.name}'),
      onTap: () => setState(() => _selected = channel),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 88,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.13)
              : Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.78)
                : color.withValues(alpha: 0.22),
            width: selected ? 1.5 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.16),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            // Channel top header (+ optional ring trigger)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    shortHeader,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                if (topActionIcon != null && onTopAction != null) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onTopAction,
                    borderRadius: BorderRadius.circular(8),
                    child: Icon(topActionIcon, color: color, size: 12),
                  ),
                ],
              ],
            ),

            // Vertical GigLab Fader + Live Mini VU Bar
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 34,
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 3.5,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                            elevation: 3,
                          ),
                          activeTrackColor:
                              muted ? Colors.white24 : color,
                          inactiveTrackColor:
                              Colors.white.withValues(alpha: 0.08),
                          thumbColor: Colors.white,
                          overlayColor: color.withValues(alpha: 0.22),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                        ),
                        child: Slider(
                          value: value.clamp(0.0, 1.0),
                          min: 0.0,
                          max: 1.0,
                          onChanged: (v) {
                            _selected = channel;
                            _setChannelLevel(channel, v);
                          },
                        ),
                      ),
                    ),
                  ),
                  // Compact VU activity column
                  Container(
                    width: 5,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor:
                          muted ? 0.0 : liveLevel.clamp(0.04, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              color.withValues(alpha: 0.65),
                              color,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Value %
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),

            // GigLab M / S buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _msButton(
                  label: 'M',
                  active: muted,
                  color: Colors.redAccent,
                  onTap: () => _toggleMute(channel),
                ),
                _msButton(
                  label: 'S',
                  active: soloed,
                  color: Colors.amberAccent,
                  onTap: () => _toggleSolo(channel),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Gradient Channel Footer Banner (signature GigLab detail)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: selected ? 0.58 : 0.34),
                    color.withValues(alpha: 0.12),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: color.withValues(alpha: selected ? 0.85 : 0.35),
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasterPanStrip({required Color glow, required bool isEs}) {
    final selected = _selected == SoundscapeMixerChannel.pan;
    const accent = Color(0xFF64FFDA);
    final spatialShort = switch (_spatialMode) {
      NeomSpatialMode.orbit => '360°',
      NeomSpatialMode.softPan => isEs ? 'Suave' : 'Soft',
      NeomSpatialMode.hardPan => isEs ? 'Estéreo' : 'Hard',
      NeomSpatialMode.crossfade => isEs ? 'Prog' : 'Prog',
      NeomSpatialMode.centered => isEs ? 'Centro' : 'Center',
    };

    return GestureDetector(
      key: const ValueKey('mixer-strip-pan'),
      onTap: () => setState(() => _selected = SoundscapeMixerChannel.pan),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 92,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.80)
                : Colors.white24,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            const Text(
              'MASTER',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            Expanded(
              child: SizedBox(
                width: 36,
                child: RotatedBox(
                  quarterTurns: 3,
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7.5,
                        elevation: 4,
                      ),
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: accent,
                      overlayColor: accent.withValues(alpha: 0.22),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                    ),
                    child: Slider(
                      value: _masterVolume.clamp(0.1, 1.0),
                      min: 0.1,
                      max: 1.0,
                      onChanged: (v) {
                        _selected = SoundscapeMixerChannel.pan;
                        _setChannelLevel(SoundscapeMixerChannel.pan, v);
                      },
                    ),
                  ),
                ),
              ),
            ),
            Text(
              '${(_masterVolume * 100).round()}%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              child: Text(
                spatialShort,
                style: const TextStyle(
                  color: accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: selected ? 0.55 : 0.28),
                    glow.withValues(alpha: 0.15),
                  ],
                ),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: accent.withValues(alpha: selected ? 0.85 : 0.40),
                ),
              ),
              child: Text(
                isEs ? 'Paneo' : 'Pan',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _msButton({
    required String label,
    required bool active,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        width: 24,
        height: 19,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: active ? color : Colors.white12,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white60,
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget _buildChannelInspector({
    required Color glow,
    required Color primary,
    required Color secondary,
    required bool isEs,
  }) {
    switch (_selected) {
      case SoundscapeMixerChannel.omming:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: NeomMantraVoice.values.map((m) {
                final sel = _mantra == m;
                return ChoiceChip(
                  label: Text(
                    m == NeomMantraVoice.none
                        ? (isEs ? 'Silencio' : 'Off')
                        : '${m.glyph} ${m.label}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: sel,
                  selectedColor: glow.withValues(alpha: 0.30),
                  backgroundColor: Colors.white10,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.white70,
                  ),
                  onSelected: (_) {
                    setState(() => _mantra = m);
                    widget.onMantraChanged(m);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            _compactSlider(
              label: isEs ? 'Ritmo de canto' : 'Chant cycle',
              valueText: '${_ommingCycleSeconds.toStringAsFixed(0)} s',
              value: _ommingCycleSeconds.clamp(6.0, 18.0),
              min: 6.0,
              max: 18.0,
              color: glow,
              onChanged: (v) {
                setState(() => _ommingCycleSeconds = v);
                widget.onOmmingCycleChanged(v);
              },
            ),
          ],
        );

      case SoundscapeMixerChannel.ambience:
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: NeomAtmosphereType.values.map((a) {
            final sel = _atmosphere == a;
            return ChoiceChip(
              label: Text(
                a.label(widget.locale),
                style: const TextStyle(fontSize: 11),
              ),
              selected: sel,
              selectedColor: Colors.cyanAccent.withValues(alpha: 0.25),
              backgroundColor: Colors.white10,
              visualDensity: VisualDensity.compact,
              labelStyle: TextStyle(
                color: sel ? Colors.white : Colors.white70,
              ),
              onSelected: (_) {
                setState(() => _atmosphere = a);
                widget.onAtmosphereChanged(a);
              },
            );
          }).toList(),
        );

      case SoundscapeMixerChannel.instrument:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: NeomInstrumentType.values.map((inst) {
                final sel = _instrument == inst;
                return ChoiceChip(
                  label: Text(
                    inst.label(widget.locale),
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: sel,
                  selectedColor: secondary.withValues(alpha: 0.28),
                  backgroundColor: Colors.white10,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.white70,
                  ),
                  onSelected: (_) {
                    setState(() => _instrument = inst);
                    widget.onInstrumentChanged(inst);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _compactSlider(
                    label: isEs ? 'Intervalo' : 'Spacing',
                    valueText: '${_instrumentIntervalSeconds.round()} s',
                    value: _instrumentIntervalSeconds.clamp(6.0, 30.0),
                    min: 6.0,
                    max: 30.0,
                    color: secondary,
                    onChanged: (v) {
                      setState(() => _instrumentIntervalSeconds = v);
                      widget.onInstrumentIntervalChanged(v);
                    },
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: widget.onTriggerInstrument,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: secondary,
                    side: BorderSide(color: secondary.withValues(alpha: 0.55)),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.notifications_active_rounded, size: 14),
                  label: Text(
                    isEs ? 'Sonar' : 'Play',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        );

      case SoundscapeMixerChannel.drone:
        final note = MusicalNoteHelper.fromFrequency(_carrierHz);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.preset.carrierHz.toStringAsFixed(1)} Hz · Δ ${widget.preset.binauralBeatHz.toStringAsFixed(1)} Hz',
                    style: TextStyle(
                      color: glow.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _carrierHz = widget.preset.carrierHz;
                      _binauralBeatHz = widget.preset.binauralBeatHz;
                      _spatialMode = widget.preset.suggestedSpatialMode;
                      _spatialIntensity =
                          widget.preset.suggestedSpatialIntensity;
                      _orbitSpeed = widget.preset.suggestedOrbitSpeed;
                      _breathRpm = widget.preset.suggestedBreathRpm;
                    });
                    widget.onApplySuggested();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: glow,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    isEs ? 'Aplicar sugerido' : 'Apply suggested',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: const [
                (136.10, 'OM 136'),
                (174.0, '174'),
                (194.18, 'Raíz 194'),
                (221.23, 'Ajna 221'),
                (432.0, '432'),
                (528.0, '528'),
              ].map((entry) {
                final sel = (_carrierHz - entry.$1).abs() < 0.8;
                return ChoiceChip(
                  label: Text(entry.$2, style: const TextStyle(fontSize: 10.5)),
                  selected: sel,
                  selectedColor: primary.withValues(alpha: 0.36),
                  backgroundColor: Colors.white10,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.white70,
                  ),
                  onSelected: (_) {
                    setState(() => _carrierHz = entry.$1);
                    widget.onCarrierHzChanged(entry.$1);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            _compactSlider(
              label: isEs
                  ? 'Frecuencia${note != null ? ' (${note.label})' : ''}'
                  : 'Carrier${note != null ? ' (${note.label})' : ''}',
              valueText: '${_carrierHz.toStringAsFixed(0)} Hz',
              value: _carrierHz.clamp(60.0, 600.0),
              min: 60.0,
              max: 600.0,
              color: glow,
              onChanged: (v) {
                setState(() => _carrierHz = v);
                widget.onCarrierHzChanged(v);
              },
            ),
            _compactSlider(
              label: isEs ? 'Beat binaural (Δ)' : 'Binaural beat (Δ)',
              valueText: '${_binauralBeatHz.toStringAsFixed(1)} Hz',
              value: _binauralBeatHz.clamp(0.0, 40.0),
              min: 0.0,
              max: 40.0,
              color: glow,
              onChanged: (v) {
                setState(() => _binauralBeatHz = v);
                widget.onBinauralBeatChanged(v);
              },
            ),
          ],
        );

      case SoundscapeMixerChannel.pan:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAnimatedPanningBar(glow),
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                (NeomSpatialMode.orbit, isEs ? 'Órbita 360°' : '360° Orbit'),
                (NeomSpatialMode.softPan, isEs ? 'Suave' : 'Soft Pan'),
                (
                  NeomSpatialMode.crossfade,
                  isEs ? 'Progresivo' : 'Progressive',
                ),
                (NeomSpatialMode.centered, isEs ? 'Centrado' : 'Centered'),
              ].map((entry) {
                final sel = _spatialMode == entry.$1;
                final suggested =
                    widget.preset.suggestedSpatialMode == entry.$1;
                return ChoiceChip(
                  label: Text(
                    suggested ? '${entry.$2} ★' : entry.$2,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                  selected: sel,
                  selectedColor:
                      const Color(0xFF64FFDA).withValues(alpha: 0.26),
                  backgroundColor: Colors.white10,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.white70,
                  ),
                  onSelected: (_) {
                    setState(() => _spatialMode = entry.$1);
                    widget.onSpatialModeChanged(entry.$1);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 2),
            _compactSlider(
              label: isEs ? 'Paneo espacial' : 'Spatial depth',
              valueText: '${(_spatialIntensity * 100).round()}%',
              value: _spatialIntensity,
              min: 0.0,
              max: 1.0,
              color: const Color(0xFF64FFDA),
              onChanged: (v) {
                setState(() => _spatialIntensity = v);
                widget.onSpatialIntensityChanged(v);
              },
            ),
            if (_spatialMode == NeomSpatialMode.orbit)
              _compactSlider(
                label: isEs ? 'Velocidad órbita' : 'Orbit speed',
                valueText: '${_orbitSpeed.toStringAsFixed(2)} Hz',
                value: _orbitSpeed.clamp(0.04, 0.35),
                min: 0.04,
                max: 0.35,
                color: const Color(0xFF64FFDA),
                onChanged: (v) {
                  setState(() => _orbitSpeed = v);
                  widget.onOrbitSpeedChanged(v);
                },
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEs
                        ? 'Respiración guiada (${_breathRpm.toStringAsFixed(1)}/min)'
                        : 'Guided breath (${_breathRpm.toStringAsFixed(1)}/min)',
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                ),
                Transform.scale(
                  scale: 0.80,
                  child: Switch.adaptive(
                    activeThumbColor: glow,
                    value: _breathEnabled,
                    onChanged: (v) {
                      setState(() => _breathEnabled = v);
                      widget.onBreathEnabledChanged(v);
                    },
                  ),
                ),
                if (widget.visualMode != NeomAmbientVisualMode.mandala &&
                    widget.visualMode != NeomAmbientVisualMode.spatial3d) ...[
                  const SizedBox(width: 6),
                  Text(
                    isEs ? 'Aura' : 'Aura',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                  Transform.scale(
                    scale: 0.78,
                    child: Switch.adaptive(
                      activeThumbColor: glow,
                      value: _overlayMandalaAura,
                      onChanged: (v) {
                        setState(() => _overlayMandalaAura = v);
                        widget.onOverlayMandalaAuraChanged(v);
                      },
                    ),
                  ),
                ],
              ],
            ),
            if (_breathEnabled)
              _compactSlider(
                label: isEs ? 'Ritmo resp.' : 'Breath rate',
                valueText: '${_breathRpm.toStringAsFixed(1)}/m',
                value: _breathRpm.clamp(3.5, 8.0),
                min: 3.5,
                max: 8.0,
                color: glow,
                onChanged: (v) {
                  setState(() => _breathRpm = v);
                  widget.onBreathRpmChanged(v);
                },
              ),
          ],
        );
    }
  }

  Widget _buildAnimatedPanningBar(Color glow) {
    final panPos = _spatialMode == NeomSpatialMode.centered
        ? 0.0
        : (math.sin(widget.timeSeconds * _orbitSpeed * 2 * math.pi) *
                _spatialIntensity)
            .clamp(-1.0, 1.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Text(
            'L',
            style: TextStyle(
              color: Colors.cyanAccent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (_, c) {
                final w = c.maxWidth;
                final x = ((panPos + 1.0) * 0.5 * (w - 12)).clamp(0.0, w - 12);
                return SizedBox(
                  height: 12,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Positioned(
                        left: x,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: glow,
                            boxShadow: [
                              BoxShadow(
                                color: glow.withValues(alpha: 0.65),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'R',
            style: TextStyle(
              color: Colors.amberAccent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _compactSlider({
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
          width: 108,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              activeTrackColor: color,
              inactiveTrackColor: Colors.white12,
              thumbColor: color,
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
          width: 46,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
