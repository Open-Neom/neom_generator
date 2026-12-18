import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_generator/data/neom_soundscape_catalog.dart';
import 'package:neom_generator/engine/audio/neom_pcm_backend.dart';
import 'package:neom_generator/engine/audio/neom_wav_sample_loader.dart';
import 'package:neom_generator/engine/neom_sine_engine.dart';
import 'package:neom_generator/engine/neom_soundscape_engine.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_catalog_page.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_player_page.dart';
import 'package:sint/sint.dart';

class _NoopPcmBackend implements NeomPcmBackend {
  @override
  Future<void> init() async {}
  @override
  Future<void> activate() async {}
  @override
  Future<void> start({
    required int sampleRate,
    required int channels,
    required int framesPerBuffer,
  }) async {}
  @override
  Future<void> waitForCapacity(int frames) async {}
  @override
  Future<void> write(Uint8List pcm) async {}
  @override
  Future<void> drain() async {}
  @override
  void interrupt() {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
  @override
  int get playedFrames => 0;
}

void main() {
  group('NeomWavSampleLoader & bundled default assets', () {
    const assetFiles = [
      ('assets/sounds/tibetan_gong.wav', 68.05),
      ('assets/sounds/singing_bowl.wav', 272.2),
      ('assets/sounds/ethereal_flute.wav', 272.2),
      ('assets/sounds/wind_chimes.wav', 272.2),
      ('assets/sounds/ambient_air_loop.wav', 272.2),
    ];

    test('all 5 default meditation WAV assets exist and decode cleanly', () {
      for (final (relativePath, refHz) in assetFiles) {
        final file = File(relativePath);
        expect(file.existsSync(), isTrue, reason: 'Missing $relativePath');
        final bytes = file.readAsBytesSync();
        final sample = NeomWavSampleLoader.decodeWavBytes(
          bytes,
          referenceHz: refHz,
        );
        expect(sample, isNotNull, reason: 'Failed to decode $relativePath');
        expect(sample!.sampleRate, 22050);
        expect(sample.durationSeconds, greaterThan(3.5));

        double peak = 0;
        for (final v in sample.samples) {
          expect(v.isFinite, isTrue);
          if (v.abs() > peak) peak = v.abs();
        }
        expect(peak, greaterThan(0.5), reason: '$relativePath too quiet');
        expect(peak, lessThanOrEqualTo(1.0));
      }
    });

    test('rejects invalid non-WAV bytes gracefully', () {
      expect(
        NeomWavSampleLoader.decodeWavBytes(Uint8List.fromList([1, 2, 3, 4])),
        isNull,
      );
    });
  });

  group('NeomSoundscapeEngine hybrid DSP', () {
    test('foldToVocalRegister keeps any carrier inside warm baritone range', () {
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(432.0),
        closeTo(108.0, 0.01),
      );
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(221.23),
        closeTo(110.615, 0.01),
      );
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(136.10),
        closeTo(136.10, 0.01),
      );
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(194.18),
        closeTo(97.09, 0.01),
      );
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(528.0),
        closeTo(132.0, 0.01),
      );
      expect(
        NeomSoundscapeEngine.foldToVocalRegister(60.0),
        closeTo(120.0, 0.01),
      );
    });

    test('disabled soundscape leaves NeomSineEngine output byte-for-byte identical', () {
      final engineA = NeomSineEngine.withBackend(_NoopPcmBackend())
        ..frequency = 221.23
        ..beat = 4.0
        ..volume = 0.6;
      final engineB = NeomSineEngine.withBackend(_NoopPcmBackend())
        ..frequency = 221.23
        ..beat = 4.0
        ..volume = 0.6;

      expect(engineA.soundscape.enabled, isFalse);
      final bufA = engineA.generateBufferForTesting(frames: 512);
      final bufB = engineB.generateBufferForTesting(frames: 512);
      expect(bufA, equals(bufB));
    });

    test('Omming breathes through active chant and quiet pause while carrier stays alive', () {
      final sc = NeomSoundscapeEngine()
        ..enabled = true
        ..droneMix = 0.7
        ..ommingMix = 0.8
        ..airMix = 0.0
        ..instrumentMix = 0.0
        ..mantra = NeomMantraVoice.om
        ..ommingCycleSeconds = 6.0;

      // Render 2.0 seconds -> mid-chant (ommingLevel high)
      for (int i = 0; i < 44100 * 2; i++) {
        final (l, r) = sc.renderSample(carrierHz: 221.23, sampleRate: 44100);
        expect(l.isFinite && r.isFinite, isTrue);
      }
      final midChantLevel = sc.snapshot.ommingLevel;
      expect(midChantLevel, greaterThan(0.55));

      // Render 3.4 more seconds (t = 5.4s of 6.0s cycle) -> breath pause (ommingLevel == 0)
      for (int i = 0; i < (44100 * 3.4).round(); i++) {
        sc.renderSample(carrierHz: 221.23, sampleRate: 44100);
      }
      expect(sc.snapshot.ommingLevel, equals(0.0));
    });

    test('hybrid WAV + DSP mode renders finite stereo audio across all layers & manual trigger', () {
      final engine = NeomSineEngine.withBackend(_NoopPcmBackend())
        ..frequency = 221.23
        ..beat = 4.0
        ..volume = 0.75;

      // Load real bundled WAV samples into the hybrid engine
      final gong = NeomWavSampleLoader.decodeWavBytes(
        File('assets/sounds/tibetan_gong.wav').readAsBytesSync(),
        referenceHz: 68.05,
      )!;
      final air = NeomWavSampleLoader.decodeWavBytes(
        File('assets/sounds/ambient_air_loop.wav').readAsBytesSync(),
        referenceHz: 272.2,
      )!;
      engine.soundscape
        ..registerInstrumentSample(NeomInstrumentType.tibetanGong, gong)
        ..registerAmbientAirSample(air);

      NeomSoundscapeCatalog.thirdEyeOm.applyTo(engine.soundscape);
      engine.soundscape.triggerInstrument(NeomInstrumentType.tibetanGong);

      final pcm = engine.generateBufferForTesting(frames: 1024);
      expect(pcm.length, 1024 * 4); // stereo 16-bit
      expect(engine.soundscape.snapshot.instrumentPulse, greaterThan(0.5));

      final view = ByteData.sublistView(pcm);
      int maxAbs = 0;
      for (int i = 0; i < 2048; i++) {
        final s = view.getInt16(i * 2, Endian.little);
        if (s.abs() > maxAbs) maxAbs = s.abs();
      }
      expect(maxAbs, greaterThan(1000));
      expect(maxAbs, lessThanOrEqualTo(32767));
    });

    test('all atmosphere and instrument DSP fallbacks render cleanly without assets', () {
      final sc = NeomSoundscapeEngine()..enabled = true;
      for (final atm in NeomAtmosphereType.values) {
        for (final inst in NeomInstrumentType.values) {
          sc
            ..atmosphere = atm
            ..instrument = inst
            ..airMix = 0.5
            ..instrumentMix = 0.6;
          if (inst != NeomInstrumentType.none) {
            sc.triggerInstrument(inst);
          }
          for (int i = 0; i < 256; i++) {
            final (l, r) = sc.renderSample(carrierHz: 136.1, sampleRate: 44100);
            expect(l.isFinite && r.isFinite, isTrue);
          }
        }
      }
    });
  });

  group('NeomSoundscapeCatalog integrity', () {
    test('contains 10 unique presets with free and PRO tiers and no medical cure claims', () {
      expect(NeomSoundscapeCatalog.all.length, 10);
      expect(NeomSoundscapeCatalog.free.length, 5);
      expect(NeomSoundscapeCatalog.pro.length, 5);

      final ids = NeomSoundscapeCatalog.all.map((p) => p.id).toSet();
      expect(ids.length, NeomSoundscapeCatalog.all.length);

      const forbidden = ['cura', 'cures', 'trata', 'treats', 'dna repair', 'reparación adn'];
      for (final preset in NeomSoundscapeCatalog.all) {
        for (final locale in const ['es', 'en']) {
          final text =
              '${preset.getName(locale)} ${preset.getDescription(locale)}'
                  .toLowerCase();
          for (final word in forbidden) {
            expect(
              RegExp(r'(^|[^\p{L}\p{N}])' + RegExp.escape(word) + r'($|[^\p{L}\p{N}])', unicode: true)
                  .hasMatch(text),
              isFalse,
              reason: '${preset.id} contained forbidden claim "$word"',
            );
          }
        }
      }
    });
  });

  group('Soundscape UI widgets', () {
    testWidgets('NeomSoundscapeCatalogPage renders presets and filters cleanly', (
      tester,
    ) async {
      Sint.locale = const Locale('es');
      addTearDown(() => Sint.locale = null);

      await tester.pumpWidget(
        SintMaterialApp(
          theme: ThemeData.dark(),
          home: const NeomSoundscapeCatalogPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Tercer Ojo · Ajna (OM)'), findsOneWidget);
      expect(find.text('Raíz · Muladhara (LAM)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('NeomSoundscapePlayerPage renders mandala and opens friendly customizer', (
      tester,
    ) async {
      Sint.locale = const Locale('es');
      addTearDown(() => Sint.locale = null);

      await tester.pumpWidget(
        SintMaterialApp(
          theme: ThemeData.dark(),
          home: const NeomSoundscapePlayerPage(
            initialPreset: NeomSoundscapeCatalog.thirdEyeOm,
            autoStart: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Tercer Ojo · Ajna (OM)'), findsOneWidget);
      expect(find.byKey(const ValueKey('soundscape-mixer-button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('soundscape-mixer-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Adapta tu experiencia'), findsOneWidget);
      expect(find.text('Voz Omming & Mantra'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -320));
      await tester.pump();
      expect(find.text('Ambiente & Aire'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
