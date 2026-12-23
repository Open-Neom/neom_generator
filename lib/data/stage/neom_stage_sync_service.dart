import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sint/sint.dart';

import '../../domain/models/neom_stage_state.dart';
import '../../ui/neom_generator_controller.dart';
import '../../ui/soundscape/neom_soundscape_visual_registry.dart';
import 'neom_stage_web_bridge.dart';

/// Coordinates multi-screen synchronization for Cyberneom Stage across:
///
/// 1. **Same-device monitors / windows** (`BroadcastChannel` + W3C Window
///    Management API `getScreenDetails()`): `< 5 ms` zero-network sync.
/// 2. **Remote screens on Wi-Fi / Internet** (Smart TVs, tablets, phones,
///    projectors via Cloud Firestore `neomStages/{code}`): public single-doc
///    read so receiver displays need **no login**.
class NeomStageSyncService {
  NeomStageSyncService._();

  static final NeomStageSyncService instance = NeomStageSyncService._();

  static const String collectionName = 'neomStages';

  final RxBool isHosting = false.obs;
  final RxString stageCode = ''.obs;
  final RxBool cloudSynced = false.obs;
  final RxString statusMessage = ''.obs;
  final Rx<NeomStageLayoutMode> layoutMode = NeomStageLayoutMode.mirror.obs;
  final RxBool promoEnabled = true.obs;
  final RxString promoLabel = NeomStageState.defaultPromoLabelEs.obs;
  final RxInt launchedWindowCount = 0.obs;
  final RxList<DetectedDisplayInfo> detectedDisplays =
      <DetectedDisplayInfo>[].obs;

  int _epochMs = DateTime.now().millisecondsSinceEpoch;
  int _sequence = 0;
  NeomGeneratorController? _controller;
  final List<StreamSubscription<dynamic>> _workers =
      <StreamSubscription<dynamic>>[];
  Timer? _cloudDebounce;
  Timer? _heartbeatTimer;
  NeomStageState? _lastState;

  /// Latest broadcast snapshot when hosting.
  NeomStageState? get currentState => _lastState;

  /// Current origin (`https://cyberneom.xyz` or local web dev server).
  String get baseOrigin => NeomStageWebBridge.currentOrigin();

  /// Shareable URL for joining the active stage from any TV, tablet, or phone.
  String shareUrl({
    NeomStageRole role = NeomStageRole.immersion,
    int tileIndex = 0,
    int tileCount = 1,
    bool? promo,
  }) {
    final code = stageCode.value;
    return NeomStageState.buildStageUrl(
      baseOrigin: baseOrigin,
      code: code.isNotEmpty ? code : null,
      role: role,
      tileIndex: tileIndex,
      tileCount: tileCount,
      promo: promo ?? promoEnabled.value,
      label: promoLabel.value != NeomStageState.defaultPromoLabelEs
          ? promoLabel.value
          : null,
    );
  }

  /// Detects all physical screens available to this browser/device.
  Future<List<DetectedDisplayInfo>> refreshDetectedDisplays() async {
    final found = await NeomStageWebBridge.detectDisplays();
    detectedDisplays.assignAll(found);
    return found;
  }

  /// Starts hosting a live multi-screen Stage synced to [controller].
  Future<String> startHosting(
    NeomGeneratorController controller, {
    String? customCode,
    bool syncCloud = true,
  }) async {
    _detachWorkers();
    _controller = controller;
    if (customCode != null && NeomStageState.isValidCode(customCode)) {
      stageCode.value = NeomStageState.sanitizeCode(customCode);
    } else if (!NeomStageState.isValidCode(stageCode.value)) {
      stageCode.value = NeomStageState.generateCode();
    }
    _epochMs = DateTime.now().millisecondsSinceEpoch;
    _sequence = 0;
    isHosting.value = true;

    // Listen to local receiver hello pings so newly opened windows get instant state!
    NeomStageWebBridge.openLocalChannel(
      onMessage: (payload) {
        if (payload['type'] == 'stage_hello' &&
            payload['code'] == stageCode.value &&
            _lastState != null) {
          _postLocalSnapshot(_lastState!);
        }
      },
    );

    _attachControllerWorkers(controller);
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _emitSnapshot(pushCloud: false),
    );

    await _emitSnapshot(pushCloud: syncCloud, immediateCloud: true);
    return stageCode.value;
  }

  /// Stops hosting and releases listeners (optionally cleans up cloud doc).
  Future<void> stopHosting({bool deleteCloudDoc = false}) async {
    final activeCode = stageCode.value;
    _detachWorkers();
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _cloudDebounce?.cancel();
    _cloudDebounce = null;
    NeomStageWebBridge.closeLocalChannel();
    isHosting.value = false;
    cloudSynced.value = false;
    launchedWindowCount.value = 0;
    statusMessage.value = '';
    _controller = null;

    if (deleteCloudDoc && NeomStageState.isValidCode(activeCode)) {
      try {
        final uid = _currentAuthUid();
        if (uid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection(collectionName)
              .doc(activeCode)
              .delete();
        }
      } catch (_) {}
    }
  }

  /// Updates host display/promo configuration and immediately broadcasts it.
  Future<void> updateConfig({
    NeomStageLayoutMode? layout,
    bool? promo,
    String? label,
  }) async {
    if (layout != null) layoutMode.value = layout;
    if (promo != null) promoEnabled.value = promo;
    if (label != null) promoLabel.value = label.trim();
    if (isHosting.value) {
      await _emitSnapshot(pushCloud: true, immediateCloud: true);
    }
  }

  /// Detects every connected screen and launches a synchronized `/stage` window
  /// positioned directly on each external screen (or opens one synchronized
  /// second window when running on a single-screen setup).
  Future<int> launchOnAllDetectedDisplays(
    NeomGeneratorController controller,
  ) async {
    if (!isHosting.value) {
      await startHosting(controller);
    }
    final displays = await refreshDetectedDisplays();
    final externalDisplays = displays.where((d) => !d.isPrimary).toList();
    final targets = externalDisplays.isNotEmpty
        ? externalDisplays
        : (displays.isNotEmpty
              ? [displays.first]
              : [
                  const DetectedDisplayInfo(
                    index: 0,
                    label: 'Pantalla 2',
                    left: 80,
                    top: 60,
                    width: 1280,
                    height: 720,
                  ),
                ]);

    final mode = layoutMode.value;
    // In Mural mode, include the host screen as tile 0 if multiple displays exist,
    // or stitch across all launched external displays.
    final totalTiles = mode == NeomStageLayoutMode.mural
        ? (targets.length > 1 ? targets.length : 2)
        : 1;

    var opened = 0;
    for (var i = 0; i < targets.length; i++) {
      final d = targets[i];
      final role = switch (mode) {
        NeomStageLayoutMode.mirror => NeomStageRole.immersion,
        NeomStageLayoutMode.mural => NeomStageRole.mural,
        NeomStageLayoutMode.roles =>
          i.isEven ? NeomStageRole.immersion : NeomStageRole.telemetry,
      };
      final tileIdx = mode == NeomStageLayoutMode.mural ? i : 0;
      final url = shareUrl(
        role: role,
        tileIndex: tileIdx,
        tileCount: totalTiles,
      );
      final ok = NeomStageWebBridge.openDisplayWindow(
        url: url,
        windowName: 'cyberneom_stage_${stageCode.value}_$i',
        left: d.left,
        top: d.top,
        width: d.width,
        height: d.height,
      );
      if (ok) opened++;
    }

    launchedWindowCount.value += opened;
    await _emitSnapshot(pushCloud: true, immediateCloud: true);
    return opened;
  }

  /// Launches a single synchronized secondary screen with a chosen [role].
  Future<bool> launchSingleScreen(
    NeomGeneratorController controller, {
    required NeomStageRole role,
    int tileIndex = 0,
    int tileCount = 1,
  }) async {
    if (!isHosting.value) {
      await startHosting(controller);
    }
    final url = shareUrl(
      role: role,
      tileIndex: tileIndex,
      tileCount: tileCount,
    );
    final ok = NeomStageWebBridge.openDisplayWindow(
      url: url,
      windowName: 'cyberneom_stage_${stageCode.value}_${role.name}_$tileIndex',
      width: 1280,
      height: 720,
    );
    if (ok) {
      launchedWindowCount.value += 1;
      await _emitSnapshot(pushCloud: true, immediateCloud: true);
    }
    return ok;
  }

  /// Subscribes a Stage receiver page to live snapshots for [code] via BOTH
  /// zero-latency local `BroadcastChannel` AND remote Cloud Firestore
  /// (`neomStages/{code}`, public single-doc get — no sign-in required).
  ///
  /// Returns a cleanup callback that cancels both subscriptions.
  VoidCallback subscribeReceiver({
    required String code,
    required void Function(NeomStageState state, String source) onState,
    void Function(String status)? onStatus,
    bool enableCloud = true,
  }) {
    final cleanCode = NeomStageState.sanitizeCode(code);
    if (!NeomStageState.isValidCode(cleanCode)) {
      onStatus?.call('invalid_code');
      return () {};
    }

    var latestUpdatedAt = -1;
    var latestSeq = -1;

    void handleIncoming(NeomStageState incoming, String source) {
      final isNewer =
          incoming.updatedAtMs > latestUpdatedAt ||
          (incoming.updatedAtMs == latestUpdatedAt &&
              incoming.sequence >= latestSeq);
      if (!isNewer) return;
      latestUpdatedAt = incoming.updatedAtMs;
      latestSeq = incoming.sequence;
      onState(incoming, source);
    }

    // 1. Local same-PC channel (< 5 ms latency, zero Firestore reads)
    NeomStageWebBridge.openLocalChannel(
      onMessage: (payload) {
        if (payload['type'] != 'stage_state') return;
        final rawState = payload['state'];
        if (rawState is! Map<String, dynamic>) return;
        final parsed = NeomStageState.tryFromMap(rawState);
        if (parsed != null && parsed.code == cleanCode) {
          handleIncoming(parsed, 'local');
        }
      },
    );
    // Ask any local host tab to reply immediately with current state
    NeomStageWebBridge.postLocalMessage(<String, dynamic>{
      'type': 'stage_hello',
      'code': cleanCode,
    });

    // 2. Remote Firestore single-doc listener (Smart TV / iPad / Phone anywhere!)
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? cloudSub;
    if (enableCloud) {
      try {
        cloudSub = FirebaseFirestore.instance
            .collection(collectionName)
            .doc(cleanCode)
            .snapshots()
            .listen(
              (snap) {
                if (!snap.exists) {
                  onStatus?.call('waiting_host');
                  return;
                }
                final parsed = NeomStageState.tryFromMap(snap.data());
                if (parsed != null) {
                  handleIncoming(parsed, 'cloud');
                }
              },
              onError: (_) {
                onStatus?.call('cloud_offline');
              },
            );
      } catch (_) {
        onStatus?.call('cloud_unavailable');
      }
    }

    return () {
      cloudSub?.cancel();
      NeomStageWebBridge.closeLocalChannel();
    };
  }

  void _attachControllerWorkers(NeomGeneratorController c) {
    void bind(dynamic rx, {bool immediate = false}) {
      if (rx is RxInterface) {
        _workers.add(
          rx.listen((_) {
            unawaited(
              _emitSnapshot(pushCloud: true, immediateCloud: immediate),
            );
          }),
        );
      }
    }

    try {
      bind(c.currentFreq);
      bind(c.currentBeat);
      bind(c.isPlaying, immediate: true);
      bind(c.centerVisualMode, immediate: true);
      bind(c.centerPortalPresetId, immediate: true);
      bind(c.useCustomCenterSymbol, immediate: true);
      bind(c.autoJourneyEnabled, immediate: true);
      bind(c.ambientOmmingEnabled, immediate: true);
      bind(c.ambientAirEnabled, immediate: true);
      bind(c.ambientInstrumentEnabled, immediate: true);
      bind(c.ambientHarmonicEnabled, immediate: true);
      bind(c.ambientPulseEnabled, immediate: true);
      bind(c.ambientSparkleEnabled, immediate: true);
    } catch (_) {
      // Safe fallback for minimal test controllers that omit optional fields.
    }
  }

  void _detachWorkers() {
    for (final w in _workers) {
      try {
        unawaited(w.cancel());
      } catch (_) {}
    }
    _workers.clear();
  }

  NeomStageState _buildSnapshotFromController() {
    final c = _controller;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _sequence++;

    double readDouble(double Function() fn, double fallback) {
      try {
        return fn();
      } catch (_) {
        return fallback;
      }
    }

    bool readBool(bool Function() fn, bool fallback) {
      try {
        return fn();
      } catch (_) {
        return fallback;
      }
    }

    String readString(String Function() fn, String fallback) {
      try {
        return fn();
      } catch (_) {
        return fallback;
      }
    }

    NeomAmbientVisualMode resolveMode() {
      try {
        final active = c?.centerVisualMode.value;
        if (active != null) return active;
        return c?.preferredLivingVisualMode.value ??
            NeomAmbientVisualMode.spatial3d;
      } catch (_) {
        return NeomAmbientVisualMode.aurora;
      }
    }

    final activeCode = stageCode.value;
    final currentMode = resolveMode();
    final rawRoot = c == null ? 432.0 : readDouble(() => c.currentFreq.value, 432.0);
    final rawBeat = c == null ? 6.0 : readDouble(() => c.currentBeat.value, 6.0);
    final rawPreset = c == null
        ? ''
        : readString(() => c.centerPortalPresetId.value, '');
    final safePreset = rawPreset.length > 64
        ? rawPreset.substring(0, 64)
        : rawPreset;
    final rawLabel = promoLabel.value.isNotEmpty
        ? promoLabel.value
        : NeomStageState.defaultPromoLabelEs;
    final safeLabel = rawLabel.length > 160
        ? rawLabel.substring(0, 160)
        : rawLabel;
    final rawOrigin = baseOrigin;
    final safePromoUrl =
        (rawOrigin.startsWith('https://') || rawOrigin.startsWith('http://'))
        ? (rawOrigin.length > 512 ? rawOrigin.substring(0, 512) : rawOrigin)
        : NeomStageState.defaultPromoUrl;

    return NeomStageState(
      code: activeCode,
      hostUid: _currentAuthUid(),
      epochMs: _epochMs,
      updatedAtMs: nowMs,
      sequence: _sequence,
      playing: c == null ? true : readBool(() => c.isPlaying.value, false),
      rootHz: rawRoot.isFinite ? rawRoot.clamp(20.0, 2400.0) : 432.0,
      beatHz: rawBeat.isFinite ? rawBeat.clamp(0.0, 100.0) : 6.0,
      visualMode: currentMode.name,
      symbolPresetId: safePreset,
      useCustomSymbol: c == null
          ? false
          : readBool(() => c.useCustomCenterSymbol.value, false),
      autoJourney: c == null
          ? false
          : readBool(() => c.autoJourneyEnabled.value, false),
      promoEnabled: promoEnabled.value,
      promoLabel: safeLabel,
      promoUrl: safePromoUrl,
      layoutMode: layoutMode.value.name,
      tileCount: detectedDisplays.length.clamp(1, 12),
      layers: <String, bool>{
        'omming': c != null && readBool(() => c.ambientOmmingEnabled.value, false),
        'air': c != null && readBool(() => c.ambientAirEnabled.value, false),
        'instrument':
            c != null && readBool(() => c.ambientInstrumentEnabled.value, false),
        'harmonic':
            c != null && readBool(() => c.ambientHarmonicEnabled.value, false),
        'pulse': c != null && readBool(() => c.ambientPulseEnabled.value, false),
        'sparkle':
            c != null && readBool(() => c.ambientSparkleEnabled.value, false),
      },
    );
  }

  Future<void> _emitSnapshot({
    required bool pushCloud,
    bool immediateCloud = false,
  }) async {
    if (!isHosting.value || !NeomStageState.isValidCode(stageCode.value)) {
      return;
    }
    final state = _buildSnapshotFromController();
    _lastState = state;
    _postLocalSnapshot(state);

    if (!pushCloud) return;
    if (immediateCloud) {
      _cloudDebounce?.cancel();
      await _writeCloudSnapshot(state);
    } else {
      _cloudDebounce?.cancel();
      _cloudDebounce = Timer(const Duration(milliseconds: 160), () {
        if (_lastState != null) {
          unawaited(_writeCloudSnapshot(_lastState!));
        }
      });
    }
  }

  void _postLocalSnapshot(NeomStageState state) {
    NeomStageWebBridge.postLocalMessage(<String, dynamic>{
      'type': 'stage_state',
      'state': state.toMap(),
    });
  }

  Future<void> _writeCloudSnapshot(NeomStageState state) async {
    final uid = _currentAuthUid();
    if (uid.isEmpty) {
      cloudSynced.value = false;
      statusMessage.value = 'local_only';
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection(collectionName)
          .doc(state.code)
          .set(state.copyWith(hostUid: uid).toMap());
      cloudSynced.value = true;
      statusMessage.value = 'cloud_live';
    } catch (_) {
      cloudSynced.value = false;
      statusMessage.value = 'local_only';
    }
  }

  String _currentAuthUid() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.isAnonymous && user.uid.isNotEmpty) {
        return user.uid;
      }
    } catch (_) {}
    return '';
  }
}
