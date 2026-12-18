import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

/// Decoded mono floating-point PCM audio sample ready for zero-allocation
/// real-time resampling inside [NeomSoundscapeEngine].
class NeomAudioSample {
  final Float32List samples;
  final int sampleRate;

  /// Reference fundamental pitch in Hz for pitch-locked melodic playback.
  final double referenceHz;

  const NeomAudioSample({
    required this.samples,
    required this.sampleRate,
    this.referenceHz = 272.2,
  });

  int get length => samples.length;
  double get durationSeconds =>
      sampleRate > 0 ? samples.length / sampleRate : 0.0;
}

/// Pure-Dart 16-bit PCM WAV decoder and asset cache for bundled default
/// soundscape assets (`packages/neom_generator/assets/sounds/*.wav`).
///
/// Works identically across Android, iOS, macOS, and Web without external
/// codec plugins or network requests.
class NeomWavSampleLoader {
  NeomWavSampleLoader._();

  static const String packageAssetPrefix =
      'packages/neom_generator/assets/sounds/';

  static const String gongAsset = '${packageAssetPrefix}tibetan_gong.wav';
  static const String singingBowlAsset =
      '${packageAssetPrefix}singing_bowl.wav';
  static const String etherealFluteAsset =
      '${packageAssetPrefix}ethereal_flute.wav';
  static const String windChimesAsset = '${packageAssetPrefix}wind_chimes.wav';
  static const String ambientAirAsset =
      '${packageAssetPrefix}ambient_air_loop.wav';

  static final Map<String, NeomAudioSample> _cache = {};

  /// Decodes standard uncompressed PCM 16-bit WAV bytes (mono or stereo) into
  /// a normalized mono [-1.0, 1.0] [NeomAudioSample].
  static NeomAudioSample? decodeWavBytes(
    Uint8List bytes, {
    double referenceHz = 272.2,
  }) {
    if (bytes.length < 44) return null;
    final view = ByteData.sublistView(bytes);

    // Check 'RIFF' and 'WAVE' signatures.
    if (bytes[0] != 0x52 ||
        bytes[1] != 0x49 ||
        bytes[2] != 0x46 ||
        bytes[3] != 0x46 ||
        bytes[8] != 0x57 ||
        bytes[9] != 0x41 ||
        bytes[10] != 0x56 ||
        bytes[11] != 0x45) {
      return null;
    }

    int offset = 12;
    int audioFormat = 0;
    int channels = 1;
    int sampleRate = 22050;
    int bitsPerSample = 16;
    int dataOffset = -1;
    int dataSize = 0;

    while (offset + 8 <= bytes.length) {
      final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final chunkSize = view.getUint32(offset + 4, Endian.little);
      final bodyOffset = offset + 8;

      if (chunkId == 'fmt ' && bodyOffset + 16 <= bytes.length) {
        audioFormat = view.getUint16(bodyOffset, Endian.little);
        channels = view.getUint16(bodyOffset + 2, Endian.little);
        sampleRate = view.getUint32(bodyOffset + 4, Endian.little);
        bitsPerSample = view.getUint16(bodyOffset + 14, Endian.little);
      } else if (chunkId == 'data') {
        dataOffset = bodyOffset;
        dataSize = chunkSize.clamp(0, bytes.length - bodyOffset);
        break;
      }

      // Chunks are word-aligned (even byte boundaries).
      offset = bodyOffset + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }

    if (audioFormat != 1 ||
        bitsPerSample != 16 ||
        channels < 1 ||
        sampleRate <= 0 ||
        dataOffset < 0 ||
        dataSize < 2) {
      return null;
    }

    final bytesPerFrame = channels * 2;
    final frameCount = dataSize ~/ bytesPerFrame;
    if (frameCount <= 0) return null;

    final pcm = Float32List(frameCount);
    const invScale = 1.0 / 32768.0;

    if (channels == 1) {
      for (int i = 0; i < frameCount; i++) {
        pcm[i] =
            view.getInt16(dataOffset + i * 2, Endian.little) * invScale;
      }
    } else {
      final invChannels = 1.0 / channels;
      for (int i = 0; i < frameCount; i++) {
        double sum = 0.0;
        final frameStart = dataOffset + i * bytesPerFrame;
        for (int ch = 0; ch < channels; ch++) {
          sum += view.getInt16(frameStart + ch * 2, Endian.little);
        }
        pcm[i] = (sum * invChannels) * invScale;
      }
    }

    return NeomAudioSample(
      samples: pcm,
      sampleRate: sampleRate,
      referenceHz: referenceHz,
    );
  }

  /// Loads and caches a bundled WAV asset via [rootBundle].
  /// Returns null gracefully if running in an asset-free test environment.
  static Future<NeomAudioSample?> loadAsset(
    String assetKey, {
    double referenceHz = 272.2,
  }) async {
    final cached = _cache[assetKey];
    if (cached != null) return cached;
    try {
      final byteData = await rootBundle.load(assetKey);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final sample = decodeWavBytes(bytes, referenceHz: referenceHz);
      if (sample != null) _cache[assetKey] = sample;
      return sample;
    } catch (_) {
      // Fallback to direct assets/sounds/ path if invoked inside package tests.
      if (assetKey.startsWith(packageAssetPrefix)) {
        final localKey =
            assetKey.substring('packages/neom_generator/'.length);
        try {
          final byteData = await rootBundle.load(localKey);
          final bytes = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          final sample = decodeWavBytes(bytes, referenceHz: referenceHz);
          if (sample != null) _cache[assetKey] = sample;
          return sample;
        } catch (_) {
          return null;
        }
      }
      return null;
    }
  }

  /// Preloads all 5 default bundled meditation assets in parallel.
  static Future<Map<String, NeomAudioSample>> loadDefaultBundle() async {
    final entries = await Future.wait([
      loadAsset(gongAsset, referenceHz: 68.05)
          .then((s) => MapEntry('gong', s)),
      loadAsset(singingBowlAsset, referenceHz: 272.2)
          .then((s) => MapEntry('bowl', s)),
      loadAsset(etherealFluteAsset, referenceHz: 272.2)
          .then((s) => MapEntry('flute', s)),
      loadAsset(windChimesAsset, referenceHz: 272.2)
          .then((s) => MapEntry('chimes', s)),
      loadAsset(ambientAirAsset, referenceHz: 272.2)
          .then((s) => MapEntry('air', s)),
    ]);

    final loaded = <String, NeomAudioSample>{};
    for (final e in entries) {
      if (e.value != null) loaded[e.key] = e.value!;
    }
    return loaded;
  }

  /// Clears cached samples (useful in unit tests).
  static void clearCache() => _cache.clear();
}
