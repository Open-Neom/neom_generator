import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../neom_soundscape_engine.dart';
import 'neom_audio_file_saver.dart';

/// Audio quality preset for offline WAV track exports.
enum NeomExportQuality {
  /// 22,050 Hz 16-bit stereo (~5.0 MB/min) — ultra-fast render, ideal for
  /// meditation drones, vocal Omming, flutes, bowls, and long 30–60 min tracks.
  standard(22050),

  /// 44,100 Hz 16-bit stereo (~10.1 MB/min) — full CD studio resolution.
  studio(44100);

  final int sampleRate;
  const NeomExportQuality(this.sampleRate);

  double estimateMegabytes(int durationMinutes) {
    final bytes = 44 + durationMinutes * 60 * sampleRate * 4;
    return bytes / (1024 * 1024);
  }
}

/// Immutable configuration describing a custom generated track export.
class NeomSoundscapeExportConfig {
  static const int minMinutes = 1;
  static const int maxMinutes = 60;

  final String title;
  final int durationMinutes;
  final NeomExportQuality quality;
  final double carrierHz;
  final double binauralBeatHz;
  final double masterVolume;
  final double fadeInSeconds;
  final double fadeOutSeconds;

  const NeomSoundscapeExportConfig({
    required this.title,
    required this.durationMinutes,
    this.quality = NeomExportQuality.standard,
    required this.carrierHz,
    required this.binauralBeatHz,
    this.masterVolume = 0.78,
    this.fadeInSeconds = 3.0,
    this.fadeOutSeconds = 5.0,
  });

  int get clampedMinutes => durationMinutes.clamp(minMinutes, maxMinutes);
  int get totalSeconds => clampedMinutes * 60;
  int get totalFrames => totalSeconds * quality.sampleRate;
  double get estimatedMegabytes => quality.estimateMegabytes(clampedMinutes);

  String buildFileName() {
    final slug = title
        .toLowerCase()
        .replaceAll(RegExp(r'[áàäâ]'), 'a')
        .replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i')
        .replaceAll(RegExp(r'[óòöô]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll(RegExp(r'[ñ]'), 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final base = slug.isEmpty ? 'cyberneom_sesion' : slug;
    return 'cyberneom_${base}_${clampedMinutes}min.wav';
  }
}

/// Cancellation handle passed to [NeomSoundscapeExporter.exportWav].
class NeomExportCancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// Faster-than-real-time offline stereo WAV track generator for Cyberneom's
/// hybrid soundscape engine (binaural drone + Omming + atmosphere + Gong/Bowl/
/// Flute + user recorded voice loops), supporting custom durations up to 60 min.
class NeomSoundscapeExporter {
  NeomSoundscapeExporter._();

  /// Builds a standard 44-byte RIFF/WAVE header for stereo 16-bit PCM.
  static Uint8List buildStereoWavHeader({
    required int sampleRate,
    required int totalFrames,
  }) {
    const channels = 2;
    const bitsPerSample = 16;
    const blockAlign = channels * (bitsPerSample ~/ 8); // 4 bytes
    final dataBytes = totalFrames * blockAlign;
    final byteRate = sampleRate * blockAlign;

    final header = ByteData(44);
    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, 36 + dataBytes, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little);  // PCM format
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataBytes, Endian.little);

    return header.buffer.asUint8List();
  }

  /// Renders the complete generative track (up to 60 minutes) offline in
  /// memory-safe chunks and delivers it through [sink] (defaults to browser
  /// download on Web or streamed file on Native).
  ///
  /// Returns null if cancelled via [cancelToken].
  static Future<NeomAudioExportResult?> exportWav({
    required NeomSoundscapeEngine sourceSoundscape,
    required NeomSoundscapeExportConfig config,
    int? overrideTotalSeconds,
    NeomWavExportSink? sink,
    NeomExportCancelToken? cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    final targetSink = sink ?? createWavExportSink();
    final sampleRate = config.quality.sampleRate;
    final sampleRateDouble = sampleRate.toDouble();
    final durationSec = (overrideTotalSeconds ?? config.totalSeconds)
        .clamp(1, NeomSoundscapeExportConfig.maxMinutes * 60);
    final totalFrames = durationSec * sampleRate;

    // Clone soundscape cleanly so live audio is never interrupted or mutated.
    final offlineSoundscape = sourceSoundscape.cloneForOfflineExport()
      ..enabled = true;

    final fileName = config.buildFileName();
    final header = buildStereoWavHeader(
      sampleRate: sampleRate,
      totalFrames: totalFrames,
    );
    await targetSink.open(fileName, header);

    const twoPi = 2.0 * pi;
    final safeCarrier = config.carrierHz.clamp(40.0, 2000.0);
    final safeBeat = config.binauralBeatHz.clamp(0.0, 50.0);
    final incL = twoPi * safeCarrier / sampleRateDouble;
    final incR = twoPi * (safeCarrier + safeBeat) / sampleRateDouble;
    final masterVol = config.masterVolume.clamp(0.05, 1.0);
    final droneScale = offlineSoundscape.droneMix.clamp(0.0, 1.0);

    final fadeInFrames = min(
      (config.fadeInSeconds * sampleRate).round(),
      totalFrames ~/ 4,
    );
    final fadeOutFrames = min(
      (config.fadeOutSeconds * sampleRate).round(),
      totalFrames ~/ 4,
    );
    final fadeOutStart = totalFrames - fadeOutFrames;

    // 16,384 stereo frames = 64 KB PCM chunk — keeps RAM flat & UI responsive.
    const framesPerChunk = 16384;
    final chunkSamples = Int16List(framesPerChunk * 2);
    final chunkBytes = chunkSamples.buffer.asUint8List();

    double phaseL = 0.0;
    double phaseR = 0.0;
    int rendered = 0;

    try {
      while (rendered < totalFrames) {
        if (cancelToken?.isCancelled == true) {
          await targetSink.abort();
          return null;
        }

        final count = min(framesPerChunk, totalFrames - rendered);
        for (int i = 0; i < count; i++) {
          final frameIdx = rendered + i;

          // Raised-cosine studio fade-in & fade-out envelope
          double env = 1.0;
          if (fadeInFrames > 0 && frameIdx < fadeInFrames) {
            env = 0.5 - 0.5 * cos((frameIdx / fadeInFrames) * pi);
          } else if (fadeOutFrames > 0 && frameIdx >= fadeOutStart) {
            final u = (totalFrames - frameIdx) / fadeOutFrames;
            env = 0.5 - 0.5 * cos(u.clamp(0.0, 1.0) * pi);
          }

          final carrierL = sin(phaseL) * masterVol * env * droneScale;
          final carrierR = sin(phaseR) * masterVol * env * droneScale;
          phaseL += incL;
          phaseR += incR;
          if (phaseL >= twoPi) phaseL -= twoPi;
          if (phaseR >= twoPi) phaseR -= twoPi;

          final (scL, scR) = offlineSoundscape.renderSample(
            carrierHz: safeCarrier,
            sampleRate: sampleRateDouble,
          );

          final mixL = NeomSoundscapeEngine.softClip(
            carrierL + scL * masterVol * env,
          );
          final mixR = NeomSoundscapeEngine.softClip(
            carrierR + scR * masterVol * env,
          );

          chunkSamples[i * 2] = (mixL * 32767.0).round().clamp(-32768, 32767);
          chunkSamples[i * 2 + 1] =
              (mixR * 32767.0).round().clamp(-32768, 32767);
        }

        final slice = count == framesPerChunk
            ? chunkBytes
            : Uint8List.sublistView(chunkBytes, 0, count * 4);
        await targetSink.writeChunk(slice);

        rendered += count;
        onProgress?.call((rendered / totalFrames).clamp(0.0, 1.0));

        // Yield to UI event loop every chunk so progress bar & Cancel stay fluid
        await Future<void>.delayed(Duration.zero);
      }

      return await targetSink.finish();
    } catch (_) {
      await targetSink.abort();
      rethrow;
    }
  }
}
