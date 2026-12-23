import 'dart:math';

import '../../ui/soundscape/neom_soundscape_visual_registry.dart';

/// Display role of a synchronized Cyberneom Stage screen.
enum NeomStageRole {
  /// Full-bleed 60 FPS living visual + luminous Neo-OM / chakra centerpiece.
  immersion,

  /// Live neuroharmonic oscilloscope, nearest musical note, Lissajous & frequency HUD.
  telemetry,

  /// Extended panoramic canvas slice (`tileIndex` of `tileCount` side-by-side screens).
  mural;

  String label(String locale) {
    final isEs = locale == 'es';
    return switch (this) {
      immersion => isEs ? 'Inmersión Viva' : 'Live Immersion',
      telemetry => isEs ? 'Telemetría & Nota' : 'Telemetry & Note',
      mural => isEs ? 'Mural Panorámico' : 'Panoramic Mural',
    };
  }

  static NeomStageRole parse(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'telemetry' || 'telemetria' || 'scope' => NeomStageRole.telemetry,
      'mural' || 'panorama' || 'triptych' => NeomStageRole.mural,
      _ => NeomStageRole.immersion,
    };
  }
}

/// Cluster coordination layout selected by the Stage host.
enum NeomStageLayoutMode {
  /// All screens display the same synchronized immersion scene.
  mirror,

  /// Screens stitch together as one continuous wide panoramic mural.
  mural,

  /// Primary screen shows Immersion while secondary screens alternate Telemetry/Immersion.
  roles;

  String label(String locale) {
    final isEs = locale == 'es';
    return switch (this) {
      mirror => isEs ? 'Espejo Sincronizado' : 'Synced Mirror',
      mural => isEs ? 'Mural Dividido' : 'Tiled Mural',
      roles => isEs ? 'Cabina por Roles' : 'Multi-Role Deck',
    };
  }

  static NeomStageLayoutMode parse(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'mural' => NeomStageLayoutMode.mural,
      'roles' => NeomStageLayoutMode.roles,
      _ => NeomStageLayoutMode.mirror,
    };
  }
}

/// Metadata describing a physical monitor/screen detected by the browser/host OS.
class DetectedDisplayInfo {
  final int index;
  final String label;
  final int left;
  final int top;
  final int width;
  final int height;
  final bool isPrimary;
  final bool isInternal;

  const DetectedDisplayInfo({
    required this.index,
    required this.label,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.isPrimary = false,
    this.isInternal = false,
  });

  String get resolutionLabel => '$width×$height';
}

/// Compact (~250-byte) generative state broadcast across all synchronized
/// Cyberneom screens (local BroadcastChannel + Cloud Firestore `neomStages/{code}`).
///
/// Every connected screen computes identical animation phase from [epochMs],
/// rendering locally at native 60 FPS with zero video streaming bandwidth.
class NeomStageState {
  static const String defaultPromoUrl = 'https://cyberneom.xyz';
  static const String defaultPromoLabelEs =
      'Escanea para continuar esta frecuencia en tu teléfono';
  static const String defaultPromoLabelEn =
      'Scan to continue this frequency on your phone';

  final String code;
  final String hostUid;
  final int epochMs;
  final int updatedAtMs;
  final int sequence;
  final bool playing;
  final double rootHz;
  final double beatHz;
  final String visualMode;
  final String symbolPresetId;
  final bool useCustomSymbol;
  final bool autoJourney;
  final bool promoEnabled;
  final String promoLabel;
  final String promoUrl;
  final String layoutMode;
  final int tileCount;
  final Map<String, bool> layers;

  const NeomStageState({
    required this.code,
    this.hostUid = '',
    required this.epochMs,
    required this.updatedAtMs,
    this.sequence = 0,
    this.playing = true,
    this.rootHz = 432.0,
    this.beatHz = 6.0,
    this.visualMode = 'spatial3d',
    this.symbolPresetId = '',
    this.useCustomSymbol = false,
    this.autoJourney = true,
    this.promoEnabled = true,
    this.promoLabel = defaultPromoLabelEs,
    this.promoUrl = defaultPromoUrl,
    this.layoutMode = 'mirror',
    this.tileCount = 1,
    this.layers = const <String, bool>{
      'omming': false,
      'air': false,
      'instrument': false,
      'harmonic': false,
      'pulse': false,
      'sparkle': false,
    },
  });

  /// Generates a clean 6-character uppercase stage code free of visually
  /// ambiguous characters (`0/O`, `1/I/L`).
  static String generateCode({Random? random}) {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rng = random ?? Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < 6; i++) {
      buf.write(alphabet[rng.nextInt(alphabet.length)]);
    }
    return buf.toString();
  }

  /// Sanitizes user-entered stage codes to uppercase alphanumeric (max 12 chars).
  static String sanitizeCode(String raw) {
    final cleaned = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleaned.length > 12) return cleaned.substring(0, 12);
    return cleaned;
  }

  static bool isValidCode(String raw) {
    final code = sanitizeCode(raw);
    return code.length >= 4 && code.length <= 12;
  }

  /// Deterministic phase time in seconds shared by all synchronized screens.
  double computeSynchronizedTimeSeconds(int nowMs) {
    final deltaMs = nowMs - epochMs;
    if (deltaMs <= 0) return 0.0;
    return deltaMs / 1000.0;
  }

  /// Resolves [visualMode] into a [NeomAmbientVisualMode] safely.
  NeomAmbientVisualMode get resolvedVisualMode {
    for (final m in NeomAmbientVisualMode.values) {
      if (m.name == visualMode) return m;
    }
    return NeomAmbientVisualMode.aurora;
  }

  NeomStageLayoutMode get resolvedLayoutMode =>
      NeomStageLayoutMode.parse(layoutMode);

  /// Brainwave band label corresponding to [beatHz].
  String brainwaveBandLabel(String locale) {
    final isEs = locale == 'es';
    if (beatHz <= 0.1) return isEs ? 'Tono Puro' : 'Pure Tone';
    if (beatHz < 4.0) return 'Delta';
    if (beatHz < 8.0) return 'Theta';
    if (beatHz < 14.0) return 'Alpha';
    if (beatHz < 30.0) return 'Beta';
    return 'Gamma';
  }

  /// Builds a clean shareable / launcher URL for opening a synced receiver screen.
  static String buildStageUrl({
    required String baseOrigin,
    String? code,
    NeomStageRole role = NeomStageRole.immersion,
    int tileIndex = 0,
    int tileCount = 1,
    bool promo = true,
    bool kiosk = false,
    String? label,
  }) {
    final cleanOrigin = baseOrigin.endsWith('/')
        ? baseOrigin.substring(0, baseOrigin.length - 1)
        : baseOrigin;
    final params = <String, String>{};
    if (code != null && isValidCode(code)) {
      params['code'] = sanitizeCode(code);
    }
    if (role != NeomStageRole.immersion) {
      params['role'] = role.name;
    }
    if (tileCount > 1) {
      params['tile'] = '$tileIndex';
      params['tiles'] = '$tileCount';
    }
    params['promo'] = promo ? '1' : '0';
    if (kiosk) {
      params['kiosk'] = '1';
    }
    if (label != null && label.trim().isNotEmpty) {
      params['label'] = label.trim();
    }
    final query = Uri(queryParameters: params).query;
    return '$cleanOrigin/stage${query.isEmpty ? '' : '?$query'}';
  }

  NeomStageState copyWith({
    String? code,
    String? hostUid,
    int? epochMs,
    int? updatedAtMs,
    int? sequence,
    bool? playing,
    double? rootHz,
    double? beatHz,
    String? visualMode,
    String? symbolPresetId,
    bool? useCustomSymbol,
    bool? autoJourney,
    bool? promoEnabled,
    String? promoLabel,
    String? promoUrl,
    String? layoutMode,
    int? tileCount,
    Map<String, bool>? layers,
  }) {
    return NeomStageState(
      code: code ?? this.code,
      hostUid: hostUid ?? this.hostUid,
      epochMs: epochMs ?? this.epochMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      sequence: sequence ?? this.sequence,
      playing: playing ?? this.playing,
      rootHz: rootHz ?? this.rootHz,
      beatHz: beatHz ?? this.beatHz,
      visualMode: visualMode ?? this.visualMode,
      symbolPresetId: symbolPresetId ?? this.symbolPresetId,
      useCustomSymbol: useCustomSymbol ?? this.useCustomSymbol,
      autoJourney: autoJourney ?? this.autoJourney,
      promoEnabled: promoEnabled ?? this.promoEnabled,
      promoLabel: promoLabel ?? this.promoLabel,
      promoUrl: promoUrl ?? this.promoUrl,
      layoutMode: layoutMode ?? this.layoutMode,
      tileCount: tileCount ?? this.tileCount,
      layers: layers ?? this.layers,
    );
  }

  Map<String, dynamic> toMap() {
    final safeCode = sanitizeCode(code);
    final safeLabel = promoLabel.length > 160
        ? promoLabel.substring(0, 160)
        : promoLabel;
    final safeUrl = promoUrl.length > 512
        ? promoUrl.substring(0, 512)
        : promoUrl;
    final safeMode = visualMode.length > 40
        ? visualMode.substring(0, 40)
        : visualMode;
    final safeSymbol = symbolPresetId.length > 64
        ? symbolPresetId.substring(0, 64)
        : symbolPresetId;
    return <String, dynamic>{
      'code': safeCode,
      'hostUid': hostUid,
      'epochMs': epochMs < 0 ? 0 : epochMs,
      'updatedAtMs': updatedAtMs < 0 ? 0 : updatedAtMs,
      'sequence': sequence < 0 ? 0 : sequence,
      'playing': playing,
      'rootHz': rootHz.clamp(20.0, 2400.0).toDouble(),
      'beatHz': beatHz.clamp(0.0, 100.0).toDouble(),
      'visualMode': safeMode.isEmpty ? 'aurora' : safeMode,
      'symbolPresetId': safeSymbol,
      'useCustomSymbol': useCustomSymbol,
      'autoJourney': autoJourney,
      'promoEnabled': promoEnabled,
      'promoLabel': safeLabel,
      'promoUrl': safeUrl,
      'layoutMode': NeomStageLayoutMode.parse(layoutMode).name,
      'tileCount': tileCount.clamp(1, 12),
      'layers': <String, bool>{
        'omming': layers['omming'] ?? false,
        'air': layers['air'] ?? false,
        'instrument': layers['instrument'] ?? false,
        'harmonic': layers['harmonic'] ?? false,
        'pulse': layers['pulse'] ?? false,
        'sparkle': layers['sparkle'] ?? false,
      },
    };
  }

  static NeomStageState? tryFromMap(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    final rawCode = raw['code']?.toString() ?? '';
    final cleanCode = sanitizeCode(rawCode);
    if (cleanCode.isEmpty) return null;

    double readNum(dynamic v, double fallback) {
      if (v is num && v.isFinite) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    int readInt(dynamic v, int fallback) {
      if (v is int) return v;
      if (v is num && v.isFinite) return v.round();
      if (v is String) return int.tryParse(v) ?? fallback;
      return fallback;
    }

    bool readBool(dynamic v, bool fallback) {
      if (v is bool) return v;
      return fallback;
    }

    final rawLayers = raw['layers'];
    final parsedLayers = <String, bool>{
      'omming': false,
      'air': false,
      'instrument': false,
      'harmonic': false,
      'pulse': false,
      'sparkle': false,
    };
    if (rawLayers is Map) {
      for (final key in parsedLayers.keys) {
        final v = rawLayers[key];
        if (v is bool) parsedLayers[key] = v;
      }
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return NeomStageState(
      code: cleanCode,
      hostUid: raw['hostUid']?.toString() ?? '',
      epochMs: readInt(raw['epochMs'], nowMs),
      updatedAtMs: readInt(raw['updatedAtMs'], nowMs),
      sequence: readInt(raw['sequence'], 0),
      playing: readBool(raw['playing'], true),
      rootHz: readNum(raw['rootHz'], 432.0).clamp(20.0, 2400.0).toDouble(),
      beatHz: readNum(raw['beatHz'], 6.0).clamp(0.0, 100.0).toDouble(),
      visualMode: raw['visualMode']?.toString().isNotEmpty == true
          ? raw['visualMode'].toString()
          : 'aurora',
      symbolPresetId: raw['symbolPresetId']?.toString() ?? '',
      useCustomSymbol: readBool(raw['useCustomSymbol'], false),
      autoJourney: readBool(raw['autoJourney'], false),
      promoEnabled: readBool(raw['promoEnabled'], true),
      promoLabel: raw['promoLabel']?.toString() ?? defaultPromoLabelEs,
      promoUrl: raw['promoUrl']?.toString().isNotEmpty == true
          ? raw['promoUrl'].toString()
          : defaultPromoUrl,
      layoutMode: NeomStageLayoutMode.parse(raw['layoutMode']?.toString()).name,
      tileCount: readInt(raw['tileCount'], 1).clamp(1, 12),
      layers: parsedLayers,
    );
  }
}
