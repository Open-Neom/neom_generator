import '../../domain/models/neom_stage_state.dart';
import 'neom_stage_web_bridge_stub.dart'
    if (dart.library.js_interop) 'neom_stage_web_bridge_web.dart'
    as impl;

/// Platform-safe bridge for multi-monitor detection (`Window Management API`),
/// zero-latency local cross-window sync (`BroadcastChannel`), popup screen
/// launching, and fullscreen control on Web (WASM & JS) with safe no-op
/// fallbacks on Mobile/Desktop.
abstract final class NeomStageWebBridge {
  static bool get supportsMultiScreenApi => impl.supportsMultiScreenApi();

  static String currentOrigin() => impl.currentOrigin();

  static Future<List<DetectedDisplayInfo>> detectDisplays() =>
      impl.detectDisplays();

  static bool openDisplayWindow({
    required String url,
    required String windowName,
    int? left,
    int? top,
    int? width,
    int? height,
  }) => impl.openDisplayWindow(
    url: url,
    windowName: windowName,
    left: left,
    top: top,
    width: width,
    height: height,
  );

  static void openLocalChannel({
    required void Function(Map<String, dynamic> payload) onMessage,
  }) => impl.openLocalChannel(onMessage: onMessage);

  static void postLocalMessage(Map<String, dynamic> payload) =>
      impl.postLocalMessage(payload);

  static void closeLocalChannel() => impl.closeLocalChannel();

  static Future<void> toggleDocumentFullscreen() =>
      impl.toggleDocumentFullscreen();
}
