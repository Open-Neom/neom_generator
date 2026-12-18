import 'dart:typed_data';

import 'neom_audio_file_saver_stub.dart'
    if (dart.library.js_interop) 'neom_audio_file_saver_web.dart'
    if (dart.library.io) 'neom_audio_file_saver_io.dart'
    as platform;

/// Result returned when an exported WAV track finishes saving or downloading.
class NeomAudioExportResult {
  final String fileName;
  final int totalBytes;
  final String? savedPath;
  final bool downloadedInBrowser;

  const NeomAudioExportResult({
    required this.fileName,
    required this.totalBytes,
    this.savedPath,
    this.downloadedInBrowser = false,
  });
}

/// Platform-specific chunked streaming writer so exporting up to 60 minutes
/// never allocates a single giant contiguous RAM buffer.
abstract interface class NeomWavExportSink {
  Future<void> open(String fileName, Uint8List wavHeader44);
  Future<void> writeChunk(Uint8List pcmChunk);
  Future<NeomAudioExportResult> finish();
  Future<void> abort();
}

NeomWavExportSink createWavExportSink() => platform.createWavExportSink();
