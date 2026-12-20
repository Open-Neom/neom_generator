import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_generator/data/neom_soundscape_catalog.dart';
import 'package:neom_generator/domain/models/incienso_session.dart';
import 'package:neom_generator/engine/audio/neom_audio_file_saver_stub.dart';
import 'package:neom_generator/engine/audio/neom_pcm_backend.dart';
import 'package:neom_generator/engine/audio/neom_propiarmonia_tracker.dart';
import 'package:neom_generator/engine/audio/neom_soundscape_exporter.dart';
import 'package:neom_generator/engine/audio/neom_wav_sample_loader.dart';
import 'package:neom_generator/engine/neom_sine_engine.dart';
import 'package:neom_generator/engine/neom_soundscape_engine.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_catalog_page.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_player_page.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_visual_registry.dart';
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

      expect(find.text('Mixer · Adapta tu experiencia'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('soundscape-giglab-mixer-console')),
        findsOneWidget,
      );
      expect(find.text('Ritmo de canto'), findsOneWidget);

      // Select Ambiente channel strip inside the GigLab-style mixer console
      await tester.tap(find.byKey(const ValueKey('mixer-strip-ambience')));
      await tester.pump();
      expect(find.text('Lluvia Suave'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('NeomSoundscapePlayerPage opens Looper and 60-min Export sheets cleanly', (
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

      // Open compact Looper dock
      await tester.tap(find.byKey(const ValueKey('soundscape-looper-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Looper de Voces & Sonidos'), findsOneWidget);
      expect(find.byKey(const ValueKey('looper-record-btn')), findsOneWidget);
      // Verify the compact dock hugs content and does not swallow the screen
      final looperRect = tester.getRect(find.byType(SingleChildScrollView).last);
      expect(looperRect.height, lessThan(380));
      Navigator.of(tester.element(find.text('Looper de Voces & Sonidos'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Open compact Export dock (all controls immediately visible without scrolling)
      await tester.tap(find.byKey(const ValueKey('soundscape-export-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Exportar y Descargar Pista'), findsOneWidget);
      expect(find.text('60 min'), findsOneWidget);
      expect(find.byKey(const ValueKey('soundscape-start-export-btn')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('Voice Looper & Offline 60-Min WAV Exporter', () {
    test('buildSeamlessLoopSample trims silence, normalizes, and crossfades smoothly', () {
      const sr = 22050;
      final raw = Float32List(sr * 3); // 3s with leading/trailing silence
      for (int i = sr ~/ 2; i < (sr * 2.5).round(); i++) {
        raw[i] = 0.25 * sin(2 * pi * 220.0 * i / sr);
      }

      final seamless = NeomSoundscapeEngine.buildSeamlessLoopSample(
        raw,
        sampleRate: sr,
      );
      expect(seamless.durationSeconds, greaterThan(1.4));
      expect(seamless.durationSeconds, lessThan(2.3));

      double peak = 0;
      for (final v in seamless.samples) {
        expect(v.isFinite, isTrue);
        if (v.abs() > peak) peak = v.abs();
      }
      expect(peak, greaterThan(0.7));
      expect(peak, lessThanOrEqualTo(1.0));
    });

    test('multi-track loopers mix into soundscape and export cleanly as stereo WAV (clamped <= 60 min)', () async {
      const cfgOverLimit = NeomSoundscapeExportConfig(
        title: 'Tercer Ojo · Ajna (OM)',
        durationMinutes: 95,
        carrierHz: 221.23,
        binauralBeatHz: 4.0,
      );
      expect(cfgOverLimit.clampedMinutes, 60);
      expect(cfgOverLimit.buildFileName(), 'cyberneom_tercer_ojo_ajna_om_60min.wav');

      final sc = NeomSoundscapeEngine()..enabled = true;
      NeomSoundscapeCatalog.thirdEyeOm.applyTo(sc);

      // Add a synthetic voice loop track
      final voiceBuf = Float32List(22050 * 2);
      for (int i = 0; i < voiceBuf.length; i++) {
        voiceBuf[i] = 0.5 * sin(2 * pi * 165.0 * i / 22050);
      }
      sc.addLoopTrack(
        name: 'Voz 1',
        sample: NeomSoundscapeEngine.buildSeamlessLoopSample(
          voiceBuf,
          sampleRate: 22050,
        ),
      );
      expect(sc.loopTracks.length, 1);

      final sink = InMemoryWavExportSink();
      double lastProgress = 0.0;
      final result = await NeomSoundscapeExporter.exportWav(
        sourceSoundscape: sc,
        config: const NeomSoundscapeExportConfig(
          title: 'Prueba Loop',
          durationMinutes: 5,
          quality: NeomExportQuality.standard,
          carrierHz: 221.23,
          binauralBeatHz: 4.0,
        ),
        overrideTotalSeconds: 2, // fast deterministic 2s render in test
        sink: sink,
        onProgress: (p) => lastProgress = p,
      );

      expect(result, isNotNull);
      expect(lastProgress, closeTo(1.0, 1e-6));
      // 44 header + 2s * 22050 frames * 4 bytes stereo = 176444 bytes
      expect(sink.bytes.length, 44 + 2 * 22050 * 4);

      final decoded = NeomWavSampleLoader.decodeWavBytes(sink.bytes);
      expect(decoded, isNotNull);
      expect(decoded!.sampleRate, 22050);
      expect(decoded.durationSeconds, closeTo(2.0, 0.01));

      double maxAbs = 0;
      for (final s in decoded.samples) {
        if (s.abs() > maxAbs) maxAbs = s.abs();
      }
      expect(maxAbs, greaterThan(0.15));
    });

    test('offline exporter supports instant cancellation', () async {
      final sc = NeomSoundscapeEngine()..enabled = true;
      final token = NeomExportCancelToken()..cancel();
      final sink = InMemoryWavExportSink();

      final result = await NeomSoundscapeExporter.exportWav(
        sourceSoundscape: sc,
        config: const NeomSoundscapeExportConfig(
          title: 'Cancel Test',
          durationMinutes: 10,
          carrierHz: 136.1,
          binauralBeatHz: 6.0,
        ),
        overrideTotalSeconds: 5,
        sink: sink,
        cancelToken: token,
      );
      expect(result, isNull);
    });

    test('harmonic pad, organic pulse, and nature/sparkle layers synthesize finite audio and survive offline clone', () {
      final sc = NeomSoundscapeEngine()
        ..enabled = true
        ..droneMix = 0.0
        ..droneWarmth = 0.0
        ..ommingMix = 0.0
        ..airMix = 0.0
        ..instrumentMix = 0.0;

      for (final pad in NeomHarmonicPadType.values.where((v) => v != NeomHarmonicPadType.none)) {
        sc.reset();
        sc.harmonicPad = pad;
        sc.harmonicMix = 0.6;
        sc.pulseMix = 0.0;
        sc.sparkleMix = 0.0;
        double peak = 0;
        for (int i = 0; i < 4410; i++) {
          final (l, r) = sc.renderSample(carrierHz: 221.23, sampleRate: 44100);
          expect(l.isFinite && r.isFinite, isTrue);
          peak = max(peak, max(l.abs(), r.abs()));
        }
        expect(peak, greaterThan(0.05), reason: 'Pad $pad should emit audio');
      }

      for (final pulse in NeomOrganicPulseType.values.where((v) => v != NeomOrganicPulseType.none)) {
        sc.reset();
        sc.harmonicMix = 0.0;
        sc.organicPulse = pulse;
        sc.pulseMix = 0.7;
        sc.sparkleMix = 0.0;
        final frames = pulse == NeomOrganicPulseType.breathWave ? 132300 : 22050;
        double peak = 0;
        for (int i = 0; i < frames; i++) {
          final (l, r) = sc.renderSample(carrierHz: 136.1, sampleRate: 44100);
          expect(l.isFinite && r.isFinite, isTrue);
          peak = max(peak, max(l.abs(), r.abs()));
        }
        expect(peak, greaterThan(0.02), reason: 'Pulse $pulse should emit audio');
      }

      for (final spk in NeomSparkleLayerType.values.where((v) => v != NeomSparkleLayerType.none)) {
        sc.reset();
        sc.harmonicMix = 0.0;
        sc.pulseMix = 0.0;
        sc.sparkleLayer = spk;
        sc.sparkleMix = 0.7;
        double peak = 0;
        for (int i = 0; i < 88200; i++) {
          final (l, r) = sc.renderSample(carrierHz: 432.0, sampleRate: 44100);
          expect(l.isFinite && r.isFinite, isTrue);
          peak = max(peak, max(l.abs(), r.abs()));
        }
        expect(peak, greaterThan(0.01), reason: 'Sparkle $spk should emit audio');
      }

      // Verify cloneForOfflineExport preserves all 3 new layers
      sc
        ..harmonicPad = NeomHarmonicPadType.etherealChoir
        ..harmonicMix = 0.5
        ..organicPulse = NeomOrganicPulseType.shamanicDrum
        ..pulseMix = 0.45
        ..sparkleLayer = NeomSparkleLayerType.caveDrops
        ..sparkleMix = 0.55;
      final copy = sc.cloneForOfflineExport();
      expect(copy.harmonicPad, NeomHarmonicPadType.etherealChoir);
      expect(copy.harmonicMix, 0.5);
      expect(copy.organicPulse, NeomOrganicPulseType.shamanicDrum);
      expect(copy.pulseMix, 0.45);
      expect(copy.sparkleLayer, NeomSparkleLayerType.caveDrops);
      expect(copy.sparkleMix, 0.55);

      // Third Eye preset uses the distinct Eye glyph rather than duplicate OM
      expect(NeomSoundscapeCatalog.thirdEyeOm.centerGlyph, '👁');
    });
  });

  group('Propiarmonía Omming Tracker & Ambient Visual Registry', () {
    test('detects sustained OM vocal chanting and rejects white noise without changing frequency', () {
      final analyzer = NeomPropiarmoniaAnalyzer();
      const sr = 22050;
      const chunkLen = 1102; // ~50 ms
      const targetCarrierHz = 272.2; // 1 octave above 136.1 Hz OM

      // 1. Feed 1.5s of white noise -> must NOT count as Omming
      final rng = Random(7);
      for (int c = 0; c < 30; c++) {
        final noise = Float32List(chunkLen);
        for (int i = 0; i < chunkLen; i++) {
          noise[i] = (rng.nextDouble() * 2 - 1) * 0.12;
        }
        analyzer.processFloatSamples(
          noise,
          sampleRate: sr,
          targetCarrierHz: targetCarrierHz,
        );
      }
      expect(analyzer.buildSnapshot(isTracking: true).totalOmmingSeconds, equals(0.0));

      // 2. Feed 2.0s of sustained 136.1 Hz vocal OM (with warm 2nd harmonic)
      int sampleIdx = 0;
      for (int c = 0; c < 40; c++) {
        final voice = Float32List(chunkLen);
        for (int i = 0; i < chunkLen; i++) {
          final t = sampleIdx++ / sr;
          voice[i] =
              0.24 * sin(2 * pi * 136.1 * t) + 0.08 * sin(2 * pi * 272.2 * t);
        }
        analyzer.processFloatSamples(
          voice,
          sampleRate: sr,
          targetCarrierHz: targetCarrierHz,
        );
      }

      final active = analyzer.buildSnapshot(isTracking: true);
      expect(active.isOmmingNow, isTrue);
      expect(active.hasOmmingActivity, isTrue);
      expect(active.totalOmmingSeconds, greaterThan(1.5));
      expect(active.ommingPhraseCount, equals(1));
      expect(active.longestOmmingSeconds, greaterThan(1.5));
      expect(active.harmonicResonance, greaterThan(0.85));
      expect(active.ommingRatio, greaterThan(0.40));

      // Zero-Omming snapshot is explicitly discardable
      const silentSnap = NeomPropiarmoniaSnapshot(
        isTracking: false,
        sessionSeconds: 120.0,
        totalOmmingSeconds: 0.4,
        ommingPhraseCount: 0,
      );
      expect(silentSnap.hasOmmingActivity, isFalse);
    });

    test('InciensoSession persists Propiarmonía Omming fields with safe defaults', () {
      final start = DateTime(2026, 12, 18, 12, 0, 0);
      final session = InciensoSession(
        id: 'prop-1',
        inciensoId: 'soundscape-third-eye-om',
        startedAt: start,
        endedAt: start.add(const Duration(minutes: 10)),
        suggestedDuration: const Duration(minutes: 10),
        ommingSeconds: 240.0,
        ommingPhraseCount: 18,
        longestOmmingSeconds: 16.5,
        ommingHarmonicScore: 0.91,
      );
      expect(session.ommingRatio, closeTo(0.40, 1e-6));

      final roundTrip = InciensoSession.fromJson(session.toJson());
      expect(roundTrip.ommingSeconds, closeTo(240.0, 1e-6));
      expect(roundTrip.ommingPhraseCount, 18);
      expect(roundTrip.longestOmmingSeconds, closeTo(16.5, 1e-6));
      expect(roundTrip.ommingHarmonicScore, closeTo(0.91, 1e-6));

      // Legacy JSON without Omming fields defaults cleanly to 0
      final legacyJson = session.toJson()
        ..remove('ommingSeconds')
        ..remove('ommingPhraseCount')
        ..remove('longestOmmingSeconds')
        ..remove('ommingHarmonicScore');
      final legacy = InciensoSession.fromJson(legacyJson);
      expect(legacy.ommingSeconds, 0.0);
      expect(legacy.ommingPhraseCount, 0);
    });

    testWidgets('Sanctuary shows Ambient Visual switcher, Panning tab, and Propiarmonía dock cleanly', (
      tester,
    ) async {
      Sint.locale = const Locale('es');
      NeomSoundscapeVisualRegistry.registeredModes = const {
        NeomAmbientVisualMode.spatial3d,
        NeomAmbientVisualMode.mandala,
        NeomAmbientVisualMode.fractal,
        NeomAmbientVisualMode.cymatics,
      };
      NeomSoundscapeVisualRegistry.ambientBuilder = (_, st) =>
          ColoredBox(key: ValueKey('injected-${st.mode.name}'), color: Colors.black);
      addTearDown(() {
        Sint.locale = null;
        NeomSoundscapeVisualRegistry.ambientBuilder = null;
        NeomSoundscapeVisualRegistry.registeredModes = const {
          NeomAmbientVisualMode.mandala,
        };
      });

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

      // Direct Ambient Visual Switcher pills visible right inside the Sanctuary
      expect(find.byKey(const ValueKey('ambient-mode-spatial3d')), findsOneWidget);
      expect(find.byKey(const ValueKey('ambient-mode-fractal')), findsOneWidget);
      expect(find.byKey(const ValueKey('ambient-mode-cymatics')), findsOneWidget);
      expect(find.byKey(const ValueKey('injected-spatial3d')), findsOneWidget);

      // Tap Cymatics ambient mode pill
      await tester.tap(find.byKey(const ValueKey('ambient-mode-cymatics')));
      await tester.pump();
      expect(find.byKey(const ValueKey('injected-cymatics')), findsOneWidget);

      // Open compact Propiarmonía Omming dock
      await tester.tap(find.byKey(const ValueKey('soundscape-propiarmonia-pill')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Propiarmonía · Práctica de Omming'), findsOneWidget);
      expect(find.byKey(const ValueKey('propiarmonia-toggle-btn')), findsOneWidget);
      Navigator.of(tester.element(find.text('Propiarmonía · Práctica de Omming'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Open GigLab-style Mixer dock and tap Master/Paneo strip
      await tester.tap(find.byKey(const ValueKey('soundscape-mixer-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const ValueKey('soundscape-giglab-mixer-console')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('mixer-strip-omming')), findsOneWidget);
      expect(find.byKey(const ValueKey('mixer-strip-ambience')), findsOneWidget);
      expect(find.byKey(const ValueKey('mixer-strip-instrument')), findsOneWidget);
      expect(find.byKey(const ValueKey('mixer-strip-drone')), findsOneWidget);
      final panStrip = find.byKey(const ValueKey('mixer-strip-pan'));
      await tester.ensureVisible(panStrip);
      await tester.pump();
      await tester.tap(panStrip);
      await tester.pump();
      expect(find.text('Paneo espacial'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets(
      'Expanding from Cámara Neom preserves pure frequency/visual mode with additive layers OFF and exposes live Hz/Beat tuner',
      (tester) async {
        Sint.locale = const Locale('es');
        NeomSoundscapeVisualRegistry.registeredModes = const {
          NeomAmbientVisualMode.spatial3d,
          NeomAmbientVisualMode.mandala,
          NeomAmbientVisualMode.cymatics,
        };
        NeomSoundscapeVisualRegistry.ambientBuilder = (_, state) => SizedBox(
          key: ValueKey('injected-${state.mode.name}'),
        );
        addTearDown(() {
          NeomSoundscapeVisualRegistry.ambientBuilder = null;
          NeomSoundscapeVisualRegistry.registeredModes = const {
            NeomAmbientVisualMode.mandala,
          };
          Sint.locale = null;
        });

        await tester.binding.setSurfaceSize(const Size(1280, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Navigate via Sint route arguments just like clicking "Ampliar" from Cámara Neom.
        await tester.pumpWidget(
          SintMaterialApp(
            theme: ThemeData.dark(),
            initialRoute: '/test-root',
            sintPages: [
              SintPage(
                name: '/test-root',
                page: () => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => Sint.toNamed(
                        NeomSoundscapeRoutes.player,
                        arguments: const {
                          'fromChamber': true,
                          'wasPlaying': false,
                          'visualMode': NeomAmbientVisualMode.cymatics,
                          'carrierHz': 437.0,
                          'binauralBeatHz': 5.0,
                        },
                      ),
                      child: const Text('Ampliar'),
                    ),
                  ),
                ),
              ),
              SintPage(
                name: NeomSoundscapeRoutes.player,
                page: () => const NeomSoundscapePlayerPage(autoStart: false),
              ),
            ],
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Ampliar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Renders pure Cymatics without additive sound layers enabled.
        expect(find.byKey(const ValueKey('injected-cymatics')), findsOneWidget);
        expect(find.text('Cámara Neom · Cimática'), findsOneWidget);
        final sc = NeomSineEngine.shared.soundscape;
        expect(sc.ommingMix, 0.0);
        expect(sc.airMix, 0.0);
        expect(sc.instrumentMix, 0.0);
        expect(sc.droneMix, 1.0);
        expect(sc.droneWarmth, 0.0);

        // Live Hz & Beat controls are visible and update frequency directly.
        expect(find.byKey(const ValueKey('soundscape-live-hz-bar')), findsOneWidget);
        expect(find.text('437 Hz'), findsOneWidget);
        expect(find.text('Beat 5.0 Hz'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('soundscape-hz-inc')));
        await tester.pump();
        expect(find.text('438 Hz'), findsOneWidget);

        // Holding + accelerates frequency upward cleanly.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('soundscape-hz-inc'))),
        );
        await tester.pump(const Duration(milliseconds: 1200));
        await gesture.up();
        await tester.pump();
        expect(NeomSineEngine.shared.frequency, greaterThan(442.0));

        // Gradually enable Omming layer by tapping its pill.
        await tester.tap(find.text('Omming'));
        await tester.pump();
        expect(sc.ommingMix, greaterThan(0.0));
        expect(sc.airMix, 0.0);
        expect(sc.instrumentMix, 0.0);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });
}
