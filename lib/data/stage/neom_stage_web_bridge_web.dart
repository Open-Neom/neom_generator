import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../../domain/models/neom_stage_state.dart';

const String _kBroadcastChannelName = 'cyberneom_stage_sync_v1';

web.BroadcastChannel? _channel;

bool supportsMultiScreenApi() {
  try {
    return (web.window as JSObject).hasProperty('getScreenDetails'.toJS).toDart;
  } catch (_) {
    return false;
  }
}

String currentOrigin() {
  try {
    final origin = web.window.location.origin;
    if (origin.startsWith('http://') || origin.startsWith('https://')) {
      return origin;
    }
  } catch (_) {}
  return NeomStageState.defaultPromoUrl;
}

int _readJsInt(JSObject obj, String prop, int fallback) {
  try {
    final v = obj.getProperty(prop.toJS);
    if (v != null && v.isA<JSNumber>()) {
      return (v as JSNumber).toDartDouble.round();
    }
  } catch (_) {}
  return fallback;
}

bool _readJsBool(JSObject obj, String prop, bool fallback) {
  try {
    final v = obj.getProperty(prop.toJS);
    if (v != null && v.isA<JSBoolean>()) {
      return (v as JSBoolean).toDart;
    }
  } catch (_) {}
  return fallback;
}

String _readJsString(JSObject obj, String prop, String fallback) {
  try {
    final v = obj.getProperty(prop.toJS);
    if (v != null && v.isA<JSString>()) {
      final s = (v as JSString).toDart.trim();
      if (s.isNotEmpty) return s;
    }
  } catch (_) {}
  return fallback;
}

/// Detects all connected physical screens via the W3C Window Management API
/// (`window.getScreenDetails()`), falling back gracefully to `window.screen`
/// when running in browsers without multi-screen permission.
Future<List<DetectedDisplayInfo>> detectDisplays() async {
  try {
    final winObj = web.window as JSObject;
    if (winObj.hasProperty('getScreenDetails'.toJS).toDart) {
      final promise = winObj.callMethod<JSPromise<JSAny?>>(
        'getScreenDetails'.toJS,
      );
      final details = await promise.toDart;
      if (details != null && details.isA<JSObject>()) {
        final detailsObj = details as JSObject;
        final screensAny = detailsObj.getProperty('screens'.toJS);
        if (screensAny != null && screensAny.isA<JSObject>()) {
          final screensObj = screensAny as JSObject;
          final len = _readJsInt(screensObj, 'length', 0);
          final result = <DetectedDisplayInfo>[];
          for (var i = 0; i < len; i++) {
            final item = screensObj.getProperty(i.toJS);
            if (item != null && item.isA<JSObject>()) {
              final s = item as JSObject;
              final primary = _readJsBool(s, 'isPrimary', i == 0);
              final internal = _readJsBool(s, 'isInternal', false);
              final rawLabel = _readJsString(
                s,
                'label',
                primary ? 'Pantalla Principal' : 'Pantalla ${i + 1}',
              );
              result.add(
                DetectedDisplayInfo(
                  index: i,
                  label: rawLabel,
                  left: _readJsInt(s, 'availLeft', _readJsInt(s, 'left', 0)),
                  top: _readJsInt(s, 'availTop', _readJsInt(s, 'top', 0)),
                  width: _readJsInt(
                    s,
                    'availWidth',
                    _readJsInt(s, 'width', 1280),
                  ),
                  height: _readJsInt(
                    s,
                    'availHeight',
                    _readJsInt(s, 'height', 720),
                  ),
                  isPrimary: primary,
                  isInternal: internal,
                ),
              );
            }
          }
          if (result.isNotEmpty) return result;
        }
      }
    }
  } catch (_) {
    // User declined permission or browser does not support getScreenDetails.
  }

  // Graceful single-screen fallback using standard window.screen
  try {
    final scr = web.window.screen;
    return [
      DetectedDisplayInfo(
        index: 0,
        label: 'Pantalla Actual',
        left: 0,
        top: 0,
        width: scr.width > 0 ? scr.width : 1280,
        height: scr.height > 0 ? scr.height : 720,
        isPrimary: true,
        isInternal: true,
      ),
    ];
  } catch (_) {
    return const <DetectedDisplayInfo>[];
  }
}

bool openDisplayWindow({
  required String url,
  required String windowName,
  int? left,
  int? top,
  int? width,
  int? height,
}) {
  try {
    final features = <String>['popup=yes', 'noopener=no', 'noreferrer=no'];
    if (left != null) features.add('left=$left');
    if (top != null) features.add('top=$top');
    if (width != null && width > 200) features.add('width=$width');
    if (height != null && height > 200) features.add('height=$height');
    final opened = web.window.open(url, windowName, features.join(','));
    return opened != null;
  } catch (_) {
    return false;
  }
}

void openLocalChannel({
  required void Function(Map<String, dynamic> payload) onMessage,
}) {
  closeLocalChannel();
  try {
    final ch = web.BroadcastChannel(_kBroadcastChannelName);
    ch.onmessage = ((web.MessageEvent event) {
      try {
        final data = event.data;
        if (data != null && data.isA<JSString>()) {
          final decoded = jsonDecode((data as JSString).toDart);
          if (decoded is Map<String, dynamic>) {
            onMessage(decoded);
          }
        }
      } catch (_) {}
    }).toJS;
    _channel = ch;
  } catch (_) {}
}

void postLocalMessage(Map<String, dynamic> payload) {
  try {
    final ch = _channel;
    if (ch != null) {
      ch.postMessage(jsonEncode(payload).toJS);
    } else {
      // Ephemeral broadcast if channel not currently open on sender
      final temp = web.BroadcastChannel(_kBroadcastChannelName);
      temp.postMessage(jsonEncode(payload).toJS);
      temp.close();
    }
  } catch (_) {}
}

void closeLocalChannel() {
  try {
    _channel?.close();
  } catch (_) {}
  _channel = null;
}

Future<void> toggleDocumentFullscreen() async {
  try {
    final doc = web.document;
    if (doc.fullscreenElement != null) {
      await doc.exitFullscreen().toDart;
    } else {
      final el = doc.documentElement;
      if (el != null) {
        await el.requestFullscreen().toDart;
      }
    }
  } catch (_) {}
}
