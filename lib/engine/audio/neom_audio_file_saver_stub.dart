import 'dart:typed_data';

import 'neom_audio_file_saver.dart';

NeomWavExportSink createWavExportSink() => InMemoryWavExportSink();

/// Lightweight in-memory sink used for unit tests or unsupported targets.
class InMemoryWavExportSink implements NeomWavExportSink {
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  String _fileName = 'cyberneom_session.wav';

  Uint8List get bytes => _buffer.toBytes();

  @override
  Future<void> open(String fileName, Uint8List wavHeader44) async {
    _fileName = fileName;
    _buffer.clear();
    _buffer.add(wavHeader44);
  }

  @override
  Future<void> writeChunk(Uint8List pcmChunk) async {
    _buffer.add(pcmChunk);
  }

  @override
  Future<NeomAudioExportResult> finish() async {
    final total = _buffer.length;
    return NeomAudioExportResult(
      fileName: _fileName,
      totalBytes: total,
    );
  }

  @override
  Future<void> abort() async {
    _buffer.clear();
  }
}
