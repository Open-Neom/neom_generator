import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../data/stage/neom_stage_sync_service.dart';
import '../../data/stage/neom_stage_web_bridge.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../domain/models/neom_stage_state.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../../utils/musical_note_helper.dart';
import '../soundscape/neom_mandala_vortex_painter.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import '../widgets/cyberneom_neo_om_icon.dart';
import '../widgets/neom_sacred_glyph.dart';
import 'neom_stage_qr_card.dart';

/// Public, zero-login multi-screen receiver for **Cyberneom Stage** (`/stage`).
///
/// Supports:
/// - **Immersion** (`role=immersion`): Full-bleed 60 FPS living visual +
///   luminous Cyberneom Neo-OM V12 (or active chakra glyph) synchronized to the
///   host's `epochMs`.
/// - **Panoramic Mural** (`role=mural&tile=0&tiles=3`): Clips and shifts a wide
///   continuous visual canvas across side-by-side monitors or projectors.
/// - **Live Telemetry** (`role=telemetry`): Phase-locked synthetic binaural
///   oscilloscope, Lissajous orbit, nearest musical note & cents tuning deck.
/// - **Promotional Kiosk** (`kiosk=1`): Autonomous rotating visual & sacred
///   frequency showcase with scannable QR to `https://cyberneom.xyz`.
class NeomStageReceiverPage extends StatefulWidget {
  final String? initialCode;
  final NeomStageRole? initialRole;
  final int? initialTileIndex;
  final int? initialTileCount;
  final bool? initialPromoEnabled;
  final bool? initialKioskMode;
  final String? initialPromoLabel;
  final NeomStageState? initialStageState;
  final bool enableNetworkSync;

  const NeomStageReceiverPage({
    super.key,
    this.initialCode,
    this.initialRole,
    this.initialTileIndex,
    this.initialTileCount,
    this.initialPromoEnabled,
    this.initialKioskMode,
    this.initialPromoLabel,
    this.initialStageState,
    this.enableNetworkSync = true,
  });

  @override
  State<NeomStageReceiverPage> createState() => _NeomStageReceiverPageState();
}

class _KioskScene {
  final double rootHz;
  final double beatHz;
  final NeomAmbientVisualMode mode;
  final String presetId;

  const _KioskScene({
    required this.rootHz,
    required this.beatHz,
    required this.mode,
    required this.presetId,
  });
}

class _NeomStageReceiverPageState extends State<NeomStageReceiverPage>
    with SingleTickerProviderStateMixin {
  static const List<_KioskScene> _kioskScenes = [
    _KioskScene(
      rootHz: 432.0,
      beatHz: 6.0,
      mode: NeomAmbientVisualMode.spatial3d,
      presetId: 'soundscape-temple-432-bowls',
    ),
    _KioskScene(
      rootHz: 528.0,
      beatHz: 7.83,
      mode: NeomAmbientVisualMode.sacredGeometry,
      presetId: 'soundscape-heart-yam',
    ),
    _KioskScene(
      rootHz: 639.0,
      beatHz: 10.0,
      mode: NeomAmbientVisualMode.aurora,
      presetId: 'soundscape-throat-ham',
    ),
    _KioskScene(
      rootHz: 285.0,
      beatHz: 4.5,
      mode: NeomAmbientVisualMode.harmonicTunnel,
      presetId: 'soundscape-sacral-vam',
    ),
    _KioskScene(
      rootHz: 174.0,
      beatHz: 3.0,
      mode: NeomAmbientVisualMode.waterRipples,
      presetId: 'soundscape-root-lam',
    ),
    _KioskScene(
      rootHz: 963.0,
      beatHz: 14.0,
      mode: NeomAmbientVisualMode.cosmicNebula,
      presetId: 'soundscape-crown-aum',
    ),
    _KioskScene(
      rootHz: 221.23,
      beatHz: 4.0,
      mode: NeomAmbientVisualMode.mandala,
      presetId: 'soundscape-third-eye-om',
    ),
  ];

  late final AnimationController _ticker;
  final TextEditingController _codeInputCtrl = TextEditingController();

  late NeomStageState _state;
  String _code = '';
  NeomStageRole _role = NeomStageRole.immersion;
  int _tileIndex = 0;
  int _tileCount = 1;
  bool _promoEnabled = true;
  bool _kioskMode = false;
  bool _showCenterSymbol = true;
  bool _hudVisible = true;
  String _syncSource = 'lobby';
  int _kioskIndex = 0;

  VoidCallback? _unsubscribe;
  Timer? _hudTimer;
  Timer? _kioskTimer;

  bool get _isEs => (Sint.locale?.languageCode ?? 'es') == 'es';
  String get _locale => _isEs ? 'es' : 'en';

  bool get _isLobby =>
      !_kioskMode &&
      !NeomStageState.isValidCode(_code) &&
      widget.initialStageState == null;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    _resolveLaunchParameters();

    if (_kioskMode) {
      _startKioskShowcase();
    } else if (NeomStageState.isValidCode(_code) && widget.enableNetworkSync) {
      _connectToStage(_code);
    }

    _scheduleHudAutoHide();
  }

  void _resolveLaunchParameters() {
    final argMap = Sint.arguments is Map
        ? Map<String, dynamic>.from(Sint.arguments as Map)
        : const <String, dynamic>{};
    final routeParams = Sint.parameters;
    final webQuery = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
    String? webPathCode;
    if (kIsWeb && Uri.base.pathSegments.length >= 2 && Uri.base.pathSegments.first == 'stage') {
      webPathCode = Uri.base.pathSegments[1];
    }

    final rawCode = widget.initialCode ??
        argMap['code']?.toString() ??
        routeParams['code'] ??
        webQuery['code'] ??
        webPathCode ??
        '';
    _code = NeomStageState.sanitizeCode(rawCode);
    _codeInputCtrl.text = _code;

    _role = widget.initialRole ??
        NeomStageRole.parse(
          argMap['role']?.toString() ?? routeParams['role'] ?? webQuery['role'],
        );

    final rawTile = widget.initialTileIndex ??
        int.tryParse('${argMap['tile'] ?? routeParams['tile'] ?? webQuery['tile'] ?? 0}') ??
        0;
    final rawTiles = widget.initialTileCount ??
        int.tryParse('${argMap['tiles'] ?? routeParams['tiles'] ?? webQuery['tiles'] ?? 1}') ??
        1;
    _tileCount = rawTiles.clamp(1, 8);
    _tileIndex = rawTile.clamp(0, _tileCount - 1);
    if (_tileCount > 1 && widget.initialRole == null &&
        (argMap['role'] ?? routeParams['role'] ?? webQuery['role']) == null) {
      _role = NeomStageRole.mural;
    }

    final rawPromo = widget.initialPromoEnabled ??
        _parseBoolFlag(argMap['promo'] ?? routeParams['promo'] ?? webQuery['promo'], defaultValue: true);
    _promoEnabled = rawPromo;

    final rawKiosk = widget.initialKioskMode ??
        _parseBoolFlag(argMap['kiosk'] ?? routeParams['kiosk'] ?? webQuery['kiosk'], defaultValue: false);
    _kioskMode = rawKiosk;

    final customLabel = widget.initialPromoLabel ??
        argMap['label']?.toString() ??
        routeParams['label'] ??
        webQuery['label'];

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (widget.initialStageState != null) {
      _state = widget.initialStageState!;
      if (_code.isEmpty && NeomStageState.isValidCode(_state.code)) {
        _code = _state.code;
      }
      _syncSource = 'local';
    } else {
      _state = NeomStageState(
        code: _code,
        epochMs: nowMs,
        updatedAtMs: nowMs,
        playing: true,
        rootHz: 432.0,
        beatHz: 6.0,
        visualMode: NeomAmbientVisualMode.aurora.name,
        promoEnabled: _promoEnabled,
        promoLabel: (customLabel != null && customLabel.trim().isNotEmpty)
            ? customLabel.trim()
            : (_isEs
                  ? NeomStageState.defaultPromoLabelEs
                  : NeomStageState.defaultPromoLabelEn),
      );
    }
  }

  static bool _parseBoolFlag(Object? raw, {required bool defaultValue}) {
    if (raw == null) return defaultValue;
    if (raw is bool) return raw;
    final s = raw.toString().trim().toLowerCase();
    if (s == '1' || s == 'true' || s == 'yes') return true;
    if (s == '0' || s == 'false' || s == 'no') return false;
    return defaultValue;
  }

  void _connectToStage(String code) {
    final clean = NeomStageState.sanitizeCode(code);
    if (!NeomStageState.isValidCode(clean)) return;
    _unsubscribe?.call();
    _kioskTimer?.cancel();
    setState(() {
      _kioskMode = false;
      _code = clean;
      _syncSource = 'connecting';
      _state = _state.copyWith(code: clean);
    });
    if (!widget.enableNetworkSync) return;

    _unsubscribe = NeomStageSyncService.instance.subscribeReceiver(
      code: clean,
      onState: (incoming, source) {
        if (!mounted) return;
        setState(() {
          _state = incoming;
          _syncSource = source;
          _promoEnabled = incoming.promoEnabled;
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (_syncSource == 'connecting' || _syncSource == 'waiting_host') {
          setState(() => _syncSource = status);
        }
      },
    );
    _scheduleHudAutoHide();
  }

  void _startKioskShowcase() {
    _unsubscribe?.call();
    _unsubscribe = null;
    _kioskTimer?.cancel();
    _kioskIndex = 0;
    _applyKioskScene(0);
    _kioskTimer = Timer.periodic(const Duration(seconds: 38), (_) {
      if (!mounted || !_kioskMode) return;
      _kioskIndex = (_kioskIndex + 1) % _kioskScenes.length;
      _applyKioskScene(_kioskIndex);
    });
    _scheduleHudAutoHide();
  }

  void _applyKioskScene(int idx) {
    final scene = _kioskScenes[idx % _kioskScenes.length];
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final nextState = _state.copyWith(
      code: 'KIOSK',
      updatedAtMs: nowMs,
      playing: true,
      rootHz: scene.rootHz,
      beatHz: scene.beatHz,
      visualMode: scene.mode.name,
      symbolPresetId: scene.presetId,
      useCustomSymbol: false,
      promoEnabled: true,
    );
    if (mounted) {
      setState(() {
        _kioskMode = true;
        _syncSource = 'kiosk';
        _promoEnabled = true;
        _state = nextState;
      });
    } else {
      _kioskMode = true;
      _syncSource = 'kiosk';
      _promoEnabled = true;
      _state = nextState;
    }
  }

  void _wakeHud() {
    if (!_hudVisible && mounted) {
      setState(() => _hudVisible = true);
    }
    _scheduleHudAutoHide();
  }

  void _scheduleHudAutoHide() {
    _hudTimer?.cancel();
    if (_isLobby) return;
    _hudTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && !_isLobby) {
        setState(() => _hudVisible = false);
      }
    });
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _hudTimer?.cancel();
    _kioskTimer?.cancel();
    _ticker.dispose();
    _codeInputCtrl.dispose();
    super.dispose();
  }

  NeomSoundscapePreset _resolvePreset(NeomStageState state) {
    if (state.symbolPresetId.isNotEmpty) {
      final found = NeomSoundscapeCatalog.byId(state.symbolPresetId);
      if (found != null) return found;
    }
    return NeomSoundscapeCatalog.thirdEyeOm;
  }

  Widget _buildLivingVisual(
    BuildContext context,
    NeomStageState state,
    double timeSeconds,
  ) {
    final preset = _resolvePreset(state);
    final mode = state.resolvedVisualMode;
    final beatPhase = timeSeconds * state.beatHz * 2 * math.pi;
    final ommingLevel = state.playing
        ? ((state.layers['omming'] == true ? 0.72 : 0.48) +
              0.12 * math.sin(timeSeconds * 0.9))
        : 0.22;

    final visualState = NeomAmbientVisualState(
      mode: mode,
      preset: preset,
      carrierHz: state.rootHz,
      binauralBeatHz: state.beatHz,
      timeSeconds: timeSeconds,
      isPlaying: state.playing,
      ommingLevel: ommingLevel.clamp(0.0, 1.0),
      beatPhase: beatPhase,
      breathValue: 0.5 + 0.5 * math.sin(timeSeconds * 0.65),
      spatialMode: NeomSpatialMode.orbit,
      spatialIntensity: 0.52,
      orbitPhase: timeSeconds * 0.45,
    );

    final built = NeomSoundscapeVisualRegistry.build(context, visualState);
    if (built != null) {
      return RepaintBoundary(child: built);
    }

    // Fallback (mandala or unregistered external GPU mode in standalone tests)
    return RepaintBoundary(
      child: CustomPaint(
        painter: NeomMandalaVortexPainter(
          timeSeconds: timeSeconds,
          primaryColor: visualState.primaryColor,
          secondaryColor: visualState.secondaryColor,
          glowColor: visualState.glowColor,
          petalCount: preset.petalCount,
          style: preset.visualStyle,
          centerGlyph: '',
          ommingLevel: visualState.ommingLevel,
          beatPhase: beatPhase,
        ),
        size: Size.infinite,
      ),
    );
  }

  String _resolvePromoQrUrl() {
    if (_kioskMode || !NeomStageState.isValidCode(_code)) {
      return _state.promoUrl.isNotEmpty
          ? _state.promoUrl
          : NeomStageState.defaultPromoUrl;
    }
    return NeomStageState.buildStageUrl(
      baseOrigin: NeomStageWebBridge.currentOrigin(),
      code: _code,
      role: NeomStageRole.immersion,
      promo: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040712),
      body: MouseRegion(
        onHover: (_) => _wakeHud(),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _wakeHud,
          child: AnimatedBuilder(
            animation: _ticker,
            builder: (context, _) {
              final nowMs = DateTime.now().millisecondsSinceEpoch;
              final rawT = _state.computeSynchronizedTimeSeconds(nowMs);
              final t = _state.playing ? rawT : rawT * 0.25;

              return Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Primary visual canvas by active role
                  if (_isLobby)
                    _buildLivingVisual(context, _state, t)
                  else if (_role == NeomStageRole.mural)
                    _buildMuralRole(context, _state, t)
                  else if (_role == NeomStageRole.telemetry)
                    _buildTelemetryRole(context, _state, t)
                  else
                    _buildImmersionRole(context, _state, t),

                  // 2. Lobby / Pairing overlay when opened without code or kiosk
                  if (_isLobby) _buildLobbyOverlay(context),

                  // 3. Promotional QR overlay (bottom-right)
                  if (!_isLobby && _promoEnabled)
                    Positioned(
                      right: 18,
                      bottom: 18,
                      child: SafeArea(
                        top: false,
                        left: false,
                        child: NeomStagePromoOverlay(
                          state: _state,
                          locale: _locale,
                          overrideQrUrl: _resolvePromoQrUrl(),
                        ),
                      ),
                    ),

                  // 4. Auto-hiding minimal Stage HUD (top bar)
                  if (!_isLobby) _buildTopHud(context),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildImmersionRole(
    BuildContext context,
    NeomStageState state,
    double t,
  ) {
    final preset = _resolvePreset(state);
    final accent = state.resolvedVisualMode.accentColor;
    final pulse = 0.5 + 0.5 * math.sin(t * math.max(0.8, state.beatHz * 0.35));

    return Stack(
      key: const ValueKey('neom-stage-immersion-view'),
      fit: StackFit.expand,
      children: [
        _buildLivingVisual(context, state, t),
        if (_showCenterSymbol)
          Center(
            child: IgnorePointer(
              child: Container(
                width: 196 + pulse * 14,
                height: 196 + pulse * 14,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.26 + pulse * 0.16),
                      const Color(0xFF060913).withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.62, 1.0],
                  ),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45 + pulse * 0.25),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28 + pulse * 0.20),
                      blurRadius: 34 + pulse * 18,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: state.useCustomSymbol
                    ? NeomSacredGlyph(
                        glyph: preset.centerGlyph,
                        size: preset.centerGlyph.length > 2 ? 64 : 76,
                        color: Colors.white.withValues(alpha: 0.94),
                        glowColor: accent,
                      )
                    : CyberneomNeoOmIcon(
                        key: const ValueKey('neom-stage-center-neo-om'),
                        size: 98,
                        color: Colors.white,
                        glowColor: accent,
                        glowSigma: 6 + pulse * 4,
                      ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMuralRole(
    BuildContext context,
    NeomStageState state,
    double t,
  ) {
    final tiles = _tileCount.clamp(1, 8);
    final tileIdx = _tileIndex.clamp(0, tiles - 1);
    final accent = state.resolvedVisualMode.accentColor;
    final pulse = 0.5 + 0.5 * math.sin(t * 1.4);

    return LayoutBuilder(
      key: const ValueKey('neom-stage-mural-view'),
      builder: (context, constraints) {
        final w = constraints.maxWidth > 0 ? constraints.maxWidth : 1280.0;
        final h = constraints.maxHeight > 0 ? constraints.maxHeight : 720.0;
        final fullW = w * tiles;
        final shiftX = -tileIdx * w;

        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: fullW,
            maxWidth: fullW,
            minHeight: h,
            maxHeight: h,
            child: Transform.translate(
              offset: Offset(shiftX, 0),
              child: SizedBox(
                width: fullW,
                height: h,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildLivingVisual(context, state, t),
                    if (_showCenterSymbol)
                      Center(
                        child: CyberneomNeoOmIcon(
                          size: math.min(h * 0.34, 240),
                          color: Colors.white.withValues(alpha: 0.94),
                          glowColor: accent,
                          glowSigma: 10 + pulse * 5,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTelemetryRole(
    BuildContext context,
    NeomStageState state,
    double t,
  ) {
    final note = MusicalNoteHelper.fromFrequency(state.rootHz);
    final band = state.brainwaveBandLabel(_locale);
    final accent = state.resolvedVisualMode.accentColor;

    return Stack(
      key: const ValueKey('neom-stage-telemetry-view'),
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: 0.22,
          child: _buildLivingVisual(context, state, t),
        ),
        Container(color: const Color(0xBF040814)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 58, 22, 22),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 780;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Metric strip: Frequency · Musical Note · Binaural Band
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        _telemetryMetricCard(
                          label: _isEs ? 'FRECUENCIA RAÍZ' : 'ROOT FREQUENCY',
                          value: '${state.rootHz.toStringAsFixed(2)} Hz',
                          subValue: note != null
                              ? '${note.periodMs.toStringAsFixed(2)} ms · λ ${note.wavelengthCm.toStringAsFixed(0)} cm'
                              : '—',
                          accent: const Color(0xFF38BDF8),
                        ),
                        _telemetryMetricCard(
                          key: const ValueKey('neom-stage-telemetry-note'),
                          label: _isEs ? 'NOTA MUSICAL MÁS CERCANA' : 'NEAREST MUSICAL NOTE',
                          value: note?.bilingualLabel ?? '—',
                          subValue: note != null
                              ? '${note.formattedCents} · ${note.exactNoteHz.toStringAsFixed(1)} Hz'
                              : '—',
                          accent: (note?.isInTune ?? false)
                              ? const Color(0xFF69F0AE)
                              : const Color(0xFFFFD54F),
                        ),
                        _telemetryMetricCard(
                          label: _isEs ? 'BEAT BINAURAL' : 'BINAURAL BEAT',
                          value: state.beatHz > 0.1
                              ? '${state.beatHz.toStringAsFixed(2)} Hz'
                              : (_isEs ? 'Puro' : 'Pure'),
                          subValue: band,
                          accent: accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Live phase-locked Oscilloscope + Lissajous
                    Expanded(
                      child: wide
                          ? Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _telemetryScopePanel(
                                    title: _isEs
                                        ? 'OSCILOSCOPIO BINAURAL SINCRONIZADO'
                                        : 'SYNCHRONIZED BINAURAL OSCILLOSCOPE',
                                    child: CustomPaint(
                                      painter: _StageSyntheticOscilloscopePainter(
                                        rootHz: state.rootHz,
                                        beatHz: state.beatHz,
                                        timeSeconds: t,
                                        accent: accent,
                                      ),
                                      size: Size.infinite,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  flex: 2,
                                  child: _telemetryScopePanel(
                                    title: _isEs
                                        ? 'FASE ARMÓNICA LISSAJOUS'
                                        : 'LISSAJOUS HARMONIC PHASE',
                                    child: CustomPaint(
                                      painter: _StageLissajousPainter(
                                        rootHz: state.rootHz,
                                        beatHz: state.beatHz,
                                        timeSeconds: t,
                                        accent: accent,
                                      ),
                                      size: Size.infinite,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _telemetryScopePanel(
                                    title: _isEs
                                        ? 'OSCILOSCOPIO BINAURAL SINCRONIZADO'
                                        : 'SYNCHRONIZED BINAURAL OSCILLOSCOPE',
                                    child: CustomPaint(
                                      painter: _StageSyntheticOscilloscopePainter(
                                        rootHz: state.rootHz,
                                        beatHz: state.beatHz,
                                        timeSeconds: t,
                                        accent: accent,
                                      ),
                                      size: Size.infinite,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  flex: 2,
                                  child: _telemetryScopePanel(
                                    title: _isEs
                                        ? 'FASE ARMÓNICA LISSAJOUS'
                                        : 'LISSAJOUS HARMONIC PHASE',
                                    child: CustomPaint(
                                      painter: _StageLissajousPainter(
                                        rootHz: state.rootHz,
                                        beatHz: state.beatHz,
                                        timeSeconds: t,
                                        accent: accent,
                                      ),
                                      size: Size.infinite,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _telemetryMetricCard({
    Key? key,
    required String label,
    required String value,
    required String subValue,
    required Color accent,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xCC091022),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.42)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Courier',
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subValue,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _telemetryScopePanel({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xB8070C1A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child)),
        ],
      ),
    );
  }

  Widget _buildLobbyOverlay(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            key: const ValueKey('neom-stage-lobby-card'),
            padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
            decoration: BoxDecoration(
              color: const Color(0xDF070C1A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.42),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.65),
                  blurRadius: 36,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CyberneomNeoOmIcon(
                  size: 62,
                  color: Colors.white,
                  glowColor: Color(0xFF38BDF8),
                  glowSigma: 6,
                ),
                const SizedBox(height: 12),
                const Text(
                  'CYBERNEOM STAGE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isEs
                      ? 'Convierte cualquier Smart TV, proyector, iPad o monitor en una pantalla sincronizada en tiempo real.'
                      : 'Turn any Smart TV, projector, tablet, or monitor into a real-time synchronized display.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  key: const ValueKey('neom-stage-code-input'),
                  controller: _codeInputCtrl,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    color: Color(0xFF64FFDA),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 5,
                  ),
                  decoration: InputDecoration(
                    hintText: 'NEOM42',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.22),
                      letterSpacing: 5,
                    ),
                    filled: true,
                    fillColor: Colors.black38,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  onSubmitted: _connectToStage,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const ValueKey('neom-stage-join-btn'),
                    onPressed: () => _connectToStage(_codeInputCtrl.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF64FFDA),
                      foregroundColor: const Color(0xFF060913),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(
                      _isEs ? 'Sincronizar Pantalla' : 'Sync Display',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('neom-stage-kiosk-btn'),
                    onPressed: _startKioskShowcase,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.storefront_rounded,
                      size: 17,
                      color: Color(0xFF38BDF8),
                    ),
                    label: Text(
                      _isEs
                          ? 'Iniciar Modo Kiosk Promocional (QR)'
                          : 'Start Promotional Kiosk Mode (QR)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Sint.offAllNamed(AppRouteConstants.generator),
                  child: Text(
                    _isEs
                        ? 'Abrir Cámara Neom completa'
                        : 'Open full Neom Chamber',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud(BuildContext context) {
    final badgeText = switch (_syncSource) {
      'local' => 'LOCAL <5ms · $_code',
      'cloud' => 'LIVE · $_code',
      'kiosk' => 'KIOSK PROMO',
      'waiting_host' => _isEs ? 'ESPERANDO HOST · $_code' : 'WAITING HOST · $_code',
      _ => _code.isNotEmpty ? 'STAGE · $_code' : 'STAGE',
    };

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 280),
        opacity: _hudVisible ? 1.0 : 0.0,
        child: IgnorePointer(
          ignoring: !_hudVisible,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  // Sync badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC070B16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF64FFDA).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CyberneomNeoOmIcon(
                          size: 16,
                          color: Colors.white,
                          glowColor: Color(0xFF38BDF8),
                          glowSigma: 1.5,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          badgeText,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            color: Color(0xFF64FFDA),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Role switcher + controls
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final r in NeomStageRole.values)
                        _hudPill(
                          key: ValueKey('neom-stage-role-${r.name}'),
                          label: r.label(_locale),
                          active: _role == r,
                          onTap: () {
                            _wakeHud();
                            setState(() {
                              _role = r;
                              if (r == NeomStageRole.mural && _tileCount < 2) {
                                _tileCount = 2;
                              }
                            });
                          },
                        ),
                      if (_role == NeomStageRole.mural)
                        _hudPill(
                          key: const ValueKey('neom-stage-tile-cycle'),
                          label: '${_tileIndex + 1}/$_tileCount',
                          active: true,
                          onTap: () {
                            _wakeHud();
                            setState(
                              () => _tileIndex = (_tileIndex + 1) % _tileCount,
                            );
                          },
                        ),
                      _hudIconBtn(
                        key: const ValueKey('neom-stage-toggle-symbol'),
                        icon: _showCenterSymbol
                            ? Icons.brightness_7_rounded
                            : Icons.brightness_5_outlined,
                        active: _showCenterSymbol,
                        tooltip: _isEs
                            ? 'Mostrar / ocultar símbolo central'
                            : 'Toggle center symbol',
                        onTap: () {
                          _wakeHud();
                          setState(
                            () => _showCenterSymbol = !_showCenterSymbol,
                          );
                        },
                      ),
                      _hudIconBtn(
                        key: const ValueKey('neom-stage-toggle-qr'),
                        icon: Icons.qr_code_2_rounded,
                        active: _promoEnabled,
                        tooltip: _isEs ? 'Mostrar / ocultar QR' : 'Toggle QR',
                        onTap: () {
                          _wakeHud();
                          setState(() => _promoEnabled = !_promoEnabled);
                        },
                      ),
                      if (kIsWeb)
                        _hudIconBtn(
                          key: const ValueKey('neom-stage-fullscreen'),
                          icon: Icons.fullscreen_rounded,
                          active: false,
                          tooltip: _isEs ? 'Pantalla completa' : 'Fullscreen',
                          onTap: () {
                            _wakeHud();
                            NeomStageWebBridge.toggleDocumentFullscreen();
                          },
                        ),
                      _hudIconBtn(
                        key: const ValueKey('neom-stage-exit-btn'),
                        icon: Icons.close_rounded,
                        active: false,
                        tooltip: _isEs ? 'Salir a Lobby' : 'Exit to Lobby',
                        onTap: () {
                          _unsubscribe?.call();
                          _kioskTimer?.cancel();
                          setState(() {
                            _kioskMode = false;
                            _code = '';
                            _syncSource = 'lobby';
                            _hudVisible = true;
                          });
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
    );
  }

  Widget _hudPill({
    Key? key,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF38BDF8).withValues(alpha: 0.25)
              : const Color(0xB8070B16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? const Color(0xFF38BDF8) : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _hudIconBtn({
    Key? key,
    required IconData icon,
    required bool active,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF64FFDA).withValues(alpha: 0.22)
                : const Color(0xB8070B16),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? const Color(0xFF64FFDA) : Colors.white24,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? const Color(0xFF64FFDA) : Colors.white70,
          ),
        ),
      ),
    );
  }
}

class _StageSyntheticOscilloscopePainter extends CustomPainter {
  final double rootHz;
  final double beatHz;
  final double timeSeconds;
  final Color accent;

  const _StageSyntheticOscilloscopePainter({
    required this.rootHz,
    required this.beatHz,
    required this.timeSeconds,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height * 0.5;
    final amp = size.height * 0.34;

    // Subtle oscilloscope graticule grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 1.0;
    for (var i = 1; i < 8; i++) {
      final x = size.width * i / 8;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var j = 1; j < 4; j++) {
      final y = size.height * j / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Visual carrier cycles scaled cleanly across the scope width
    final baseCycles = (2.0 + (rootHz / 110.0)).clamp(2.5, 9.0);
    final beatCycles = (beatHz / 2.5).clamp(0.0, 4.0);
    const steps = 220;

    final leftPath = Path();
    final rightPath = Path();
    final sumPath = Path();

    for (var i = 0; i <= steps; i++) {
      final u = i / steps;
      final x = u * size.width;
      final phaseL = (u * baseCycles + timeSeconds * 1.1) * 2 * math.pi;
      final phaseR =
          (u * (baseCycles + beatCycles * 0.18) + timeSeconds * (1.1 + beatHz * 0.04)) *
              2 *
              math.pi;
      final yL = midY - math.sin(phaseL) * amp * 0.65;
      final yR = midY - math.sin(phaseR) * amp * 0.65;
      final ySum = midY - ((math.sin(phaseL) + math.sin(phaseR)) * 0.5) * amp;

      if (i == 0) {
        leftPath.moveTo(x, yL);
        rightPath.moveTo(x, yR);
        sumPath.moveTo(x, ySum);
      } else {
        leftPath.lineTo(x, yL);
        rightPath.lineTo(x, yR);
        sumPath.lineTo(x, ySum);
      }
    }

    canvas.drawPath(
      leftPath,
      Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawPath(
      rightPath,
      Paint()
        ..color = const Color(0xFFBA68C8).withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawPath(
      sumPath,
      Paint()
        ..color = accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      sumPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _StageSyntheticOscilloscopePainter old) =>
      old.timeSeconds != timeSeconds ||
      old.rootHz != rootHz ||
      old.beatHz != beatHz ||
      old.accent != accent;
}

class _StageLissajousPainter extends CustomPainter {
  final double rootHz;
  final double beatHz;
  final double timeSeconds;
  final Color accent;

  const _StageLissajousPainter({
    required this.rootHz,
    required this.beatHz,
    required this.timeSeconds,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = math.min(size.width, size.height) * 0.40;
    final ratio = beatHz > 0.1
        ? ((rootHz + beatHz) / math.max(1.0, rootHz)).clamp(1.005, 1.5)
        : 1.0;
    final a = 2.0 + ((rootHz / 220.0).floor() % 3);
    final b = a * ratio + 0.5;
    final delta = timeSeconds * math.max(0.6, beatHz * 0.35);

    final path = Path();
    const samples = 260;
    for (var i = 0; i <= samples; i++) {
      final theta = (i / samples) * 2 * math.pi;
      final x = center.dx + math.sin(a * theta + delta) * radius;
      final y = center.dy + math.sin(b * theta) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = accent.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _StageLissajousPainter old) =>
      old.timeSeconds != timeSeconds ||
      old.rootHz != rootHz ||
      old.beatHz != beatHz ||
      old.accent != accent;
}
