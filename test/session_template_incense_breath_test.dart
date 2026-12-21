import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_commons/ui/widgets/neom_session_post_card.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_core/domain/model/neom/neom_session_post_data.dart';
import 'package:neom_generator/engine/audio/neom_propiarmonia_tracker.dart';
import 'package:neom_generator/engine/breath/neom_optical_breath_analyzer.dart';
import 'package:neom_generator/engine/neom_soundscape_engine.dart';
import 'package:neom_generator/ui/neom_generator_controller.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_visual_registry.dart';
import 'package:neom_generator/ui/widgets/chamber_cinema_view.dart';
import 'package:neom_generator/ui/widgets/chamber_post_session_invite_dialog.dart';
import 'package:neom_generator/ui/widgets/neom_burning_incense_widget.dart';
import 'package:sint/sint.dart';

class _ImmersionMixerTestController implements NeomGeneratorController {
  @override
  final RxBool isPlaying = true.obs;
  @override
  final RxBool playbackRequested = true.obs;
  @override
  final RxDouble currentFreq = 432.0.obs;
  @override
  final RxDouble currentBeat = 6.0.obs;
  @override
  final RxDouble currentVol = 0.6.obs;
  @override
  final RxBool isRecording = false.obs;
  @override
  final RxDouble detectedFrequency = 0.0.obs;
  @override
  final RxBool isTrackingOmming = false.obs;
  @override
  final Rx<NeomPropiarmoniaSnapshot> propiarmoniaSnapshot =
      const NeomPropiarmoniaSnapshot().obs;
  @override
  final RxDouble voiceVisualSensitivity = 1.15.obs;
  @override
  final Rxn<NeomAmbientVisualMode> centerVisualMode =
      Rxn<NeomAmbientVisualMode>(NeomAmbientVisualMode.mandala);
  @override
  final Rx<NeomAmbientVisualMode> preferredLivingVisualMode =
      NeomAmbientVisualMode.mandala.obs;
  @override
  final RxString centerPortalPresetId = 'soundscape-third-eye-om'.obs;
  @override
  final RxBool useCustomCenterSymbol = false.obs;
  @override
  final RxBool autoJourneyEnabled = false.obs;

  @override
  final RxBool ambientOmmingEnabled = false.obs;
  @override
  final RxDouble ambientOmmingMix = 0.55.obs;
  @override
  final Rx<NeomMantraVoice> ambientMantra = NeomMantraVoice.om.obs;
  @override
  final RxBool ambientAirEnabled = false.obs;
  @override
  final RxDouble ambientAirMix = 0.35.obs;
  @override
  final Rx<NeomAtmosphereType> ambientAtmosphere =
      NeomAtmosphereType.cosmicWind.obs;
  @override
  final RxBool ambientInstrumentEnabled = false.obs;
  @override
  final RxDouble ambientInstrumentMix = 0.45.obs;
  @override
  final Rx<NeomInstrumentType> ambientInstrument =
      NeomInstrumentType.tibetanGong.obs;
  @override
  final RxBool ambientHarmonicEnabled = false.obs;
  @override
  final RxDouble ambientHarmonicMix = 0.45.obs;
  @override
  final Rx<NeomHarmonicPadType> ambientHarmonic =
      NeomHarmonicPadType.tanpura.obs;
  @override
  final RxBool ambientPulseEnabled = false.obs;
  @override
  final RxDouble ambientPulseMix = 0.42.obs;
  @override
  final Rx<NeomOrganicPulseType> ambientPulse =
      NeomOrganicPulseType.heartbeat.obs;
  @override
  final RxBool ambientSparkleEnabled = false.obs;
  @override
  final RxDouble ambientSparkleMix = 0.40.obs;
  @override
  final Rx<NeomSparkleLayerType> ambientSparkle =
      NeomSparkleLayerType.starlight.obs;

  @override
  Future<void> toggleOmmingPractice() async {
    isTrackingOmming.toggle();
    propiarmoniaSnapshot.value = NeomPropiarmoniaSnapshot(
      isTracking: isTrackingOmming.value,
      isOmmingNow: isTrackingOmming.value,
      liveRms: isTrackingOmming.value ? 0.55 : 0.0,
      detectedVocalHz: isTrackingOmming.value ? 136.1 : 0.0,
      harmonicResonance: isTrackingOmming.value ? 0.92 : 0.0,
    );
  }

  @override
  void setVolume(double v, {bool? rightOrLeft}) => currentVol.value = v;

  @override
  void setVoiceVisualSensitivity(double v) => voiceVisualSensitivity.value = v;

  @override
  void setCenterVisualMode(NeomAmbientVisualMode? mode) =>
      centerVisualMode.value = mode;

  @override
  void toggleAmbientOmming() => ambientOmmingEnabled.toggle();
  @override
  void setAmbientOmmingMix(double v) => ambientOmmingMix.value = v;
  @override
  void toggleAmbientAir() => ambientAirEnabled.toggle();
  @override
  void setAmbientAirMix(double v) => ambientAirMix.value = v;
  @override
  void toggleAmbientInstrument() => ambientInstrumentEnabled.toggle();
  @override
  void setAmbientInstrumentMix(double v) => ambientInstrumentMix.value = v;
  @override
  void toggleAmbientHarmonic() => ambientHarmonicEnabled.toggle();
  @override
  void setAmbientHarmonicMix(double v) => ambientHarmonicMix.value = v;
  @override
  void toggleAmbientPulse() => ambientPulseEnabled.toggle();
  @override
  void setAmbientPulseMix(double v) => ambientPulseMix.value = v;
  @override
  void toggleAmbientSparkle() => ambientSparkleEnabled.toggle();
  @override
  void setAmbientSparkleMix(double v) => ambientSparkleMix.value = v;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _IncenseTestController implements NeomGeneratorController {
  @override
  final RxBool isPlaying = true.obs;
  @override
  final RxDouble wavePhase = 0.0.obs;
  @override
  final RxInt freeSessionMinutes = 10.obs;
  @override
  final RxInt activeInciensoRevision = 0.obs;

  double _progress = 0.35;
  Duration _elapsed = const Duration(minutes: 3, seconds: 30);

  @override
  Duration? get incenseTotalDuration =>
      freeSessionMinutes.value > 0
          ? Duration(minutes: freeSessionMinutes.value)
          : null;

  @override
  Duration get sessionElapsed => _elapsed;

  @override
  Duration? get sessionRemaining => incenseTotalDuration == null
      ? null
      : incenseTotalDuration! - _elapsed;

  @override
  double get incenseProgress => _progress;

  @override
  String get activeIncenseLabel => 'Incienso Sagrado';

  void setProgress(double p) {
    _progress = p;
    _elapsed = Duration(seconds: (600 * p).round());
    wavePhase.value += 0.1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Part 1: Full Session Template Restoration (NeomSessionPostData)', () {
    test('round-trips full template & breathing telemetry fields cleanly', () {
      const original = NeomSessionPostData(
        durationSeconds: 720,
        frequencyHz: 432.0,
        beatHz: 6.5,
        musicalNote: 'A4',
        neuroState: 'calm',
        coherencePercent: 86,
        omCount: 12,
        ommingSeconds: 95,
        ommingPercent: 13,
        vocalHarmonyPercent: 88,
        symbolGlyph: 'ॐ',
        visualScene: 'Aurora',
        primaryColorValue: 0xFF00BFA5,
        glowColorValue: 0xFF64FFDA,
        soundLayers: ['ॐ AUM', 'Viento Cósmico', 'Coro Celestial'],
        achievements: ['om_master', 'conscious_breath'],
        note: 'Sesión muy profunda',
        feelingAfter: '✨ En paz',
        visualModeKey: 'aurora',
        symbolPresetId: 'ajna_om',
        useCustomSymbol: true,
        soundLayerKeys: [
          'om:aum',
          'air:cosmicWind',
          'harm:celestialChoir',
          'sparkle:crystalChimes',
        ],
        autoJourney: true,
        detectedBreathRpm: 6.0,
        detectedBreathCount: 18,
        breathSensorSource: 'webcam',
      );

      final parsed = NeomSessionPostData.tryParse(original.toJsonString());
      expect(parsed, isNotNull);
      expect(parsed!.hasFullTemplate, isTrue);
      expect(parsed.hasBreathTelemetry, isTrue);
      expect(parsed.visualModeKey, 'aurora');
      expect(parsed.symbolPresetId, 'ajna_om');
      expect(parsed.useCustomSymbol, isTrue);
      expect(parsed.soundLayerKeys, [
        'om:aum',
        'air:cosmicWind',
        'harm:celestialChoir',
        'sparkle:crystalChimes',
      ]);
      expect(parsed.autoJourney, isTrue);
      expect(parsed.detectedBreathRpm, closeTo(6.0, 0.05));
      expect(parsed.detectedBreathCount, 18);
      expect(parsed.breathSensorSource, 'webcam');
    });

    test('legacy v1 JSON without template fields still parses safely', () {
      const legacyJson =
          '{"v":1,"durationSec":180,"frequencyHz":528,"beatHz":4,"neuroState":"calm"}';
      final parsed = NeomSessionPostData.tryParse(legacyJson);
      expect(parsed, isNotNull);
      expect(parsed!.hasFullTemplate, isFalse);
      expect(parsed.hasBreathTelemetry, isFalse);
      expect(parsed.frequencyHz, 528.0);
      expect(parsed.beatHz, 4.0);
    });

    test('NeomGeneratorController restores full session template via loadRouteArguments', () async {
      final controller = NeomGeneratorController();
      addTearDown(controller.onClose);

      // Build a full session template payload from a configured state.
      controller.setCenterVisualMode(NeomAmbientVisualMode.cosmicNebula);
      controller.centerPortalPresetId.value = 'soundscape-third-eye-om';
      controller.useCustomCenterSymbol.value = true;
      controller.ambientMantra.value = NeomMantraVoice.yam;
      controller.ambientOmmingEnabled.value = true;
      controller.ambientAtmosphere.value = NeomAtmosphereType.oceanBreath;
      controller.ambientAirEnabled.value = true;
      controller.ambientHarmonic.value = NeomHarmonicPadType.tanpura;
      controller.ambientHarmonicEnabled.value = true;
      controller.ambientSparkle.value = NeomSparkleLayerType.starlight;
      controller.ambientSparkleEnabled.value = true;
      controller.currentFreq.value = 528.0;
      controller.currentBeat.value = 7.5;
      controller.neuroState.value = NeomNeuroState.calm;
      controller.setAutoJourney(true);

      final exported = ChamberPostSessionInviteDialog.buildSessionData(
        controller,
        elapsed: const Duration(minutes: 5),
      );
      expect(exported.visualModeKey, 'cosmicNebula');
      expect(exported.symbolPresetId, 'soundscape-third-eye-om');
      expect(exported.useCustomSymbol, isTrue);
      expect(exported.autoJourney, isTrue);
      expect(
        exported.soundLayerKeys,
        containsAll([
          'om:yam',
          'air:oceanBreath',
          'harm:tanpura',
          'sparkle:starlight',
        ]),
      );

      // Reset controller to a totally different state, then restore via route args!
      controller.resetToCyberneticOm();
      controller.ambientOmmingEnabled.value = false;
      controller.ambientAirEnabled.value = false;
      controller.ambientHarmonicEnabled.value = false;
      controller.ambientSparkleEnabled.value = false;
      controller.setAutoJourney(false);

      await controller.loadRouteArguments(<String, dynamic>{
        'carrierHz': exported.frequencyHz,
        'binauralBeatHz': exported.beatHz,
        'sessionTemplate': exported.toJson(),
      });

      expect(controller.currentFreq.value, closeTo(528.0, 0.01));
      expect(controller.currentBeat.value, closeTo(7.5, 0.01));
      expect(
        controller.centerVisualMode.value,
        NeomAmbientVisualMode.cosmicNebula,
      );
      expect(controller.centerPortalPresetId.value, 'soundscape-third-eye-om');
      expect(controller.useCustomCenterSymbol.value, isTrue);
      expect(controller.ambientOmmingEnabled.value, isTrue);
      expect(controller.ambientMantra.value, NeomMantraVoice.yam);
      expect(controller.ambientAirEnabled.value, isTrue);
      expect(controller.ambientAtmosphere.value, NeomAtmosphereType.oceanBreath);
      expect(controller.ambientHarmonicEnabled.value, isTrue);
      expect(
        controller.ambientHarmonic.value,
        NeomHarmonicPadType.tanpura,
      );
      expect(controller.ambientSparkleEnabled.value, isTrue);
      expect(
        controller.ambientSparkle.value,
        NeomSparkleLayerType.starlight,
      );
      expect(controller.ambientInstrumentEnabled.value, isFalse);
      expect(controller.ambientPulseEnabled.value, isFalse);
      expect(controller.autoJourneyEnabled.value, isTrue);
    });

    testWidgets('NeomSessionPostCard displays breath strip and full-session tune CTA', (
      tester,
    ) async {
      const data = NeomSessionPostData(
        durationSeconds: 300,
        frequencyHz: 432.0,
        beatHz: 6.0,
        visualModeKey: 'aurora',
        symbolPresetId: 'ajna_om',
        soundLayerKeys: ['om:aum'],
        detectedBreathRpm: 6.2,
        detectedBreathCount: 14,
        breathSensorSource: 'webcam',
      );
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: NeomSessionPostCard(
                data: data,
                onTuneTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('neom-session-breath-strip')), findsOneWidget);
      expect(find.textContaining('6.2'), findsWidgets);
      expect(find.byKey(const ValueKey('neom-session-tune-cta')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('neom-session-tune-cta')));
      expect(tapped, isTrue);
    });
  });

  group('Part 2: Burning Incense Stick Animation', () {
    testWidgets('renders horizontal & vertical burning incense at 0%, 50%, 100% without errors', (
      tester,
    ) async {
      final ctrl = _IncenseTestController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Column(
              children: [
                NeomBurningIncenseWidget(
                  controller: ctrl,
                  axis: Axis.horizontal,
                ),
                const SizedBox(height: 12),
                NeomBurningIncenseWidget(
                  controller: ctrl,
                  axis: Axis.vertical,
                ),
              ],
            ),
          ),
        ),
      );

      for (final p in [0.0, 0.5, 1.0]) {
        ctrl.setProgress(p);
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull);
      }

      expect(
        find.byKey(const ValueKey('chamber-burning-incense-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('chamber-burning-incense-vertical')),
        findsOneWidget,
      );
    });
  });

  group('Part 3: Acoustic & Optical Breathing Rate Detection', () {
    test('acoustic estimator detects 6.0 RPM periodic breath airflow bursts', () {
      final analyzer = NeomPropiarmoniaAnalyzer();
      const sampleRate = 22050;
      const chunkLen = 1102; // ~50 ms
      final rng = Random(42);
      const breathPeriodSec = 10.0; // 6.0 RPM

      // Simulate 28 seconds of periodic turbulent exhale/inhale bursts.
      for (int c = 0; c < 560; c++) {
        final tStart = c * (chunkLen / sampleRate);
        final phase = (tStart % breathPeriodSec) / breathPeriodSec;
        // Raised-cosine airflow burst during first 45% of each 10s cycle.
        final amp = phase < 0.45
            ? 0.055 * sin(pi * (phase / 0.45))
            : 0.002;
        final buf = Float32List(chunkLen);
        double prev = 0.0;
        for (int i = 0; i < chunkLen; i++) {
          final white = (rng.nextDouble() * 2.0 - 1.0);
          // Mild low-pass coloring (~1.2 kHz ZCR turbulent airflow).
          final colored = 0.55 * white + 0.45 * prev;
          prev = colored;
          buf[i] = (colored * amp).clamp(-1.0, 1.0);
        }
        analyzer.processFloatSamples(
          buf,
          sampleRate: sampleRate,
          targetCarrierHz: 136.1,
        );
      }

      final snap = analyzer.buildSnapshot(isTracking: true);
      expect(snap.hasBreathActivity, isTrue);
      expect(snap.detectedBreathRpm, inInclusiveRange(5.2, 6.8));
      expect(snap.detectedBreathCount, greaterThanOrEqualTo(2));
      // Airflow turbulence must NOT falsely count as OM chanting!
      expect(snap.hasOmmingActivity, isFalse);
    });

    test('acoustic estimator rejects flat room noise without fabricating RPM', () {
      final analyzer = NeomPropiarmoniaAnalyzer();
      const sampleRate = 22050;
      const chunkLen = 1102;
      final rng = Random(7);

      for (int c = 0; c < 400; c++) {
        final buf = Float32List(chunkLen);
        for (int i = 0; i < chunkLen; i++) {
          buf[i] = (rng.nextDouble() * 2.0 - 1.0) * 0.003;
        }
        analyzer.processFloatSamples(
          buf,
          sampleRate: sampleRate,
          targetCarrierHz: 432.0,
        );
      }

      final snap = analyzer.buildSnapshot(isTracking: true);
      expect(snap.hasBreathActivity, isFalse);
      expect(snap.detectedBreathRpm, 0.0);
    });

    test('optical webcam analyzer detects 6.0 RPM and 12.0 RPM chest motion from luminance frames', () {
      final analyzer = NeomOpticalBreathAnalyzer();
      const w = 64;
      const h = 48;
      const dt = 0.1; // 10 FPS

      Uint8List makeTorsoFrame(double shoulderY) {
        final bytes = Uint8List(w * h);
        for (int y = 0; y < h; y++) {
          // Smooth horizontal shoulder edge around shoulderY inside chest ROI.
          final dist = y - shoulderY;
          final val = (128.0 + 70.0 * (dist / (1.0 + dist.abs()))).round().clamp(0, 255);
          for (int x = 0; x < w; x++) {
            bytes[y * w + x] = val;
          }
        }
        return bytes;
      }

      // 26 seconds at 6.0 RPM (period = 10.0 s) with +/- 1.4 px vertical rise/fall.
      for (int i = 0; i < 260; i++) {
        final t = i * dt;
        final shoulderY = 31.0 - 1.4 * sin(2 * pi * t / 10.0);
        analyzer.processLuminanceFrame(
          makeTorsoFrame(shoulderY),
          width: w,
          height: h,
          dtSeconds: dt,
        );
      }

      final snap6 = analyzer.buildSnapshot(isTracking: true);
      expect(snap6.hasSubject, isTrue);
      expect(snap6.hasBreathActivity, isTrue);
      expect(snap6.detectedBreathRpm, inInclusiveRange(5.4, 6.6));
      expect(snap6.detectedBreathCount, greaterThanOrEqualTo(2));

      // Reset and verify 12.0 RPM (period = 5.0 s).
      analyzer.reset();
      for (int i = 0; i < 240; i++) {
        final t = i * dt;
        final shoulderY = 31.0 - 1.2 * sin(2 * pi * t / 5.0);
        analyzer.processLuminanceFrame(
          makeTorsoFrame(shoulderY),
          width: w,
          height: h,
          dtSeconds: dt,
        );
      }

      final snap12 = analyzer.buildSnapshot(isTracking: true);
      expect(snap12.hasBreathActivity, isTrue);
      expect(snap12.detectedBreathRpm, inInclusiveRange(11.0, 13.0));
    });

    test('optical webcam analyzer reports hasSubject=false on dark/covered lens', () {
      final analyzer = NeomOpticalBreathAnalyzer();
      final blank = Uint8List(64 * 48); // all zeros
      for (int i = 0; i < 120; i++) {
        analyzer.processLuminanceFrame(blank, width: 64, height: 48, dtSeconds: 0.1);
      }
      final snap = analyzer.buildSnapshot(isTracking: true);
      expect(snap.hasSubject, isFalse);
      expect(snap.hasBreathActivity, isFalse);
    });
  });

  group('Part 4: Immersion Centered Top Bar, Live Mixer & Meditation Voice Mic', () {
    testWidgets(
      'Immersion top bar centers scenes, places Mixer left and Salir far right, opens Mixer, and toggles continuous live voice mic',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctrl = _ImmersionMixerTestController();
        await tester.pumpWidget(
          MaterialApp(
            home: ChamberCinemaView(controller: ctrl),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final mixerFinder = find.byKey(const ValueKey('chamber-cinema-mixer-toggle'));
        final exitFinder = find.byKey(const ValueKey('chamber-cinema-exit'));
        final liveMicFinder = find.byKey(const ValueKey('chamber-cinema-live-mic'));
        final mandalaFinder = find.byKey(const ValueKey('cinema-scene-mandala'));

        expect(mixerFinder, findsOneWidget);
        expect(exitFinder, findsOneWidget);
        expect(liveMicFinder, findsOneWidget);
        expect(mandalaFinder, findsOneWidget);

        final mixerRect = tester.getRect(mixerFinder);
        final exitRect = tester.getRect(exitFinder);
        final mandalaRect = tester.getRect(mandalaFinder);
        final liveMicRect = tester.getRect(liveMicFinder);

        // Mixer on left, scenes centered in the middle, Salir at the far right
        expect(mixerRect.right, lessThan(mandalaRect.left));
        expect(exitRect.left, greaterThan(liveMicRect.right));
        expect(exitRect.right, greaterThan(1300));

        // Open floating Mixer and verify all 6 layer sliders + master + voice card
        await tester.tap(mixerFinder);
        await tester.pump(const Duration(milliseconds: 150));

        expect(find.byKey(const ValueKey('chamber-cinema-mixer-panel')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-master')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-omming')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-air')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-instrument')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-harmonic')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-pulse')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-slider-sparkle')), findsOneWidget);
        expect(find.byKey(const ValueKey('mixer-voice-reactive-card')), findsOneWidget);

        // Close Mixer via close button
        await tester.tap(find.byKey(const ValueKey('chamber-cinema-mixer-close')));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(const ValueKey('chamber-cinema-mixer-panel')), findsNothing);

        // Toggle live meditation mic ON and verify live voice indicator appears
        await tester.tap(liveMicFinder);
        await tester.pump(const Duration(milliseconds: 150));
        expect(ctrl.isTrackingOmming.value, isTrue);
        expect(
          find.byKey(const ValueKey('chamber-cinema-voice-live-badge')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
