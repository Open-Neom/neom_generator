import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'neom_audio_file_saver.dart';

NeomWavExportSink createWavExportSink() => _IoWavExportSink();

/// Streams PCM chunks directly to disk (constant ~512 KB RAM even for 60 min!).
/// Saves to the user's Downloads directory when available (macOS/Android/Windows/Linux)
/// or to `Documents/CyberneomExports` on iOS.
class _IoWavExportSink implements NeomWavExportSink {
  File? _outputFile;
  IOSink? _sink;
  String _fileName = 'cyberneom_session.wav';
  int _totalBytes = 0;

  @override
  Future<void> open(String fileName, Uint8List wavHeader44) async {
    _fileName = fileName;
    _totalBytes = 0;

    Directory baseDir;
    try {
      baseDir = await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
    } catch (_) {
      baseDir = await getApplicationDocumentsDirectory();
    }

    final exportDir = Directory('${baseDir.path}/CyberneomExports');
    if (!exportDir.existsSync()) {
      exportDir.createSync(recursive: true);
    }
    _outputFile = File('${exportDir.path}/$fileName');
    _sink = _outputFile!.openWrite();
    _sink!.add(wavHeader44);
    _totalBytes += wavHeader44.length;
  }

  @override
  Future<void> writeChunk(Uint8List pcmChunk) async {
    if (_sink == null || pcmChunk.isEmpty) return;
    _sink!.add(Uint8List.fromList(pcmChunk));
    _totalBytes += pcmChunk.length;
  }

  @override
  Future<NeomAudioExportResult> finish() async {
    await _sink?.flush();
    await _sink?.close();
    _sink = null;

    return NeomAudioExportResult(
      fileName: _fileName,
      totalBytes: _totalBytes,
      savedPath: _outputFile?.path,
      downloadedInBrowser: false,
    );
  }

  @override
  Future<void> abort() async {
    try {
      await _sink?.close();
    } catch (_) {}
    _sink = null;
    try {
      if (_outputFile != null && _outputFile!.existsSync()) {
        _outputFile!.deleteSync();
      }
    } catch (_) {}
    _outputFile = null;
    _totalBytes = 0;
  }
}
