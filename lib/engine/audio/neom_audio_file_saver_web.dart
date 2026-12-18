import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'neom_audio_file_saver.dart';

NeomWavExportSink createWavExportSink() => _WebWavExportSink();

/// Streams WAV chunks into a browser [web.Blob] (array of chunked parts) and
/// triggers an immediate native download without copying into one giant array.
class _WebWavExportSink implements NeomWavExportSink {
  final List<web.BlobPart> _parts = [];
  String _fileName = 'cyberneom_session.wav';
  int _totalBytes = 0;

  @override
  Future<void> open(String fileName, Uint8List wavHeader44) async {
    _fileName = fileName;
    _parts.clear();
    _totalBytes = wavHeader44.length;
    _parts.add(Uint8List.fromList(wavHeader44).toJS);
  }

  @override
  Future<void> writeChunk(Uint8List pcmChunk) async {
    if (pcmChunk.isEmpty) return;
    _totalBytes += pcmChunk.length;
    // Copy slice so exporter can safely reuse its working buffer.
    _parts.add(Uint8List.fromList(pcmChunk).toJS);
  }

  @override
  Future<NeomAudioExportResult> finish() async {
    final blob = web.Blob(
      _parts.toJS,
      web.BlobPropertyBag(type: 'audio/wav'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = _fileName
      ..style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();

    // Allow the browser download manager to start reading the blob before revoking.
    unawaited(
      Future<void>.delayed(const Duration(seconds: 15), () {
        web.URL.revokeObjectURL(url);
      }),
    );

    final bytes = _totalBytes;
    _parts.clear();
    return NeomAudioExportResult(
      fileName: _fileName,
      totalBytes: bytes,
      downloadedInBrowser: true,
    );
  }

  @override
  Future<void> abort() async {
    _parts.clear();
    _totalBytes = 0;
  }
}
