import '../../domain/models/neom_stage_state.dart';

bool supportsMultiScreenApi() => false;

String currentOrigin() => NeomStageState.defaultPromoUrl;

Future<List<DetectedDisplayInfo>> detectDisplays() async =>
    const <DetectedDisplayInfo>[];

bool openDisplayWindow({
  required String url,
  required String windowName,
  int? left,
  int? top,
  int? width,
  int? height,
}) => false;

void openLocalChannel({
  required void Function(Map<String, dynamic> payload) onMessage,
}) {}

void postLocalMessage(Map<String, dynamic> payload) {}

void closeLocalChannel() {}

Future<void> toggleDocumentFullscreen() async {}
