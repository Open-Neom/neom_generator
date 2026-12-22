import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_core/domain/model/neom/neom_chamber_preset.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_core/domain/model/neom/neom_session_post_data.dart';
import 'package:neom_generator/data/implementations/incienso_tracker.dart';
import 'package:neom_generator/data/neom_soundscape_catalog.dart';
import 'package:neom_generator/data/translations/generator_es_translations.dart';
import 'package:neom_generator/domain/models/incienso.dart';
import 'package:neom_generator/domain/models/neom_soundscape_preset.dart';
import 'package:neom_generator/engine/neom_breath_engine.dart';
import 'package:neom_generator/engine/neom_frequency_painter_engine.dart';
import 'package:neom_generator/engine/neom_modulator_engine.dart';
import 'package:neom_generator/ui/neom_generator_controller.dart';
import 'package:neom_generator/ui/painters/perimeter_wave_painter.dart';
import 'package:neom_generator/ui/soundscape/neom_soundscape_visual_registry.dart';
import 'package:neom_generator/ui/web/neom_generator_web_page.dart';
import 'package:neom_generator/ui/widgets/chamber_controls.dart';
import 'package:neom_generator/utils/enums/neom_numeric_target.dart';
import 'package:neom_generator/utils/enums/neom_spatial_mode.dart';
import 'package:sint/sint.dart';

/// Supplies real UI observables without starting audio, a mic or Firebase.
class _WebController extends SintController implements NeomGeneratorController {
  final fields = <Symbol, dynamic>{
    #currentFreq: 178.0.obs,
    #currentBeat: 0.0.obs,
    #currentVol: .5.obs,
    #currentOctave: 0.obs,
    #posX: 0.0.obs,
    #posY: 0.0.obs,
    #posZ: 0.0.obs,
    #activeNumericTarget: NeomNumericTarget.rootFrequency.obs,
    #modulationDepth: .3.obs,
    #isPlaying: false.obs,
    #playbackRequested: false.obs,
    #isPlaybackTransitioning: false.obs,
    #playbackError: ''.obs,
    #recordingSaveError: ''.obs,
    #isRecording: false.obs,
    #detectedFrequency: 178.0.obs,
    #micWaveform: <double>[].obs,
    #chamberPreset: NeomChamberPreset(),
    #isAdmin: false,
    #existsInChamber: false.obs,
    #isUpdate: false.obs,
    #frequencyDescription: ''.obs,
    #oscTimeScale: 1.0.obs,
    #showCircuitWave: true.obs,
    #showPerimeterWave: true.obs,
    #neuroState: NeomNeuroState.neutral.obs,
    #inciensoCount: 0,
    #inciensoTracker: InciensoTracker(),
    #sessionElapsed: Duration.zero,
    #isIsochronicEnabled: false.obs,
    #isochronicFreq: 4.0.obs,
    #isochronicDuty: .5.obs,
    #isModulationEnabled: true.obs,
    #modulationType: NeomModulationType.none.obs,
    #spatialMode: NeomSpatialMode.orbit.obs,
    #spatialIntensity: .5.obs,
    #orbitSpeed: .15.obs,
    #orbitDirection: 1.obs,
    #breathMode: NeomBreathMode.off.obs,
    #breathRate: 6.0.obs,
    #breathDepth: .5.obs,
    #painterEngine: NeomFrequencyPainterEngine(),
    #freeSessionMinutes: 0.obs,
    #focusMode: false.obs,
    #softTransitions: true.obs,
    #channelCheckRunning: false.obs,
    #favoriteSessionIds: <String>[].obs,
    #reflectionBeforeFeeling: ''.obs,
    #canReflectSession: false.obs,
    #sessionRemaining: null,
    #activeIncienso: null,
    #centerVisualMode: Rxn<NeomAmbientVisualMode>(),
    #centerPortalPresetId: NeomSoundscapeCatalog.thirdEyeOm.id.obs,
    #useCustomCenterSymbol: false.obs,
    #preferredLivingVisualMode: NeomAmbientVisualMode.spatial3d.obs,
    #ambientOmmingEnabled: false.obs,
    #ambientAirEnabled: false.obs,
    #ambientInstrumentEnabled: false.obs,
    #cinemaMode: false.obs,
  };

  @override
  void setCinemaMode(bool enabled) {
    (fields[#cinemaMode] as RxBool).value = enabled;
  }

  @override
  void toggleCinemaMode() => setCinemaMode(!(fields[#cinemaMode] as RxBool).value);

  @override
  void setCenterVisualMode(NeomAmbientVisualMode? mode) {
    (fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>).value = mode;
    if (mode == null) {
      (fields[#useCustomCenterSymbol] as RxBool).value = false;
    }
  }

  @override
  void cycleCenterVisualMode(int delta) {
    const order = <NeomAmbientVisualMode?>[
      null,
      NeomAmbientVisualMode.spatial3d,
      NeomAmbientVisualMode.mandala,
      NeomAmbientVisualMode.cymatics,
    ];
    final current =
        (fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>).value;
    final idx = (order.indexOf(current) + delta) % order.length;
    setCenterVisualMode(order[idx < 0 ? idx + order.length : idx]);
  }

  @override
  void selectCenterSymbolPreset(
    NeomSoundscapePreset preset, {
    bool promoteToAnimatedIfCybernetic = true,
  }) {
    (fields[#centerPortalPresetId] as RxString).value = preset.id;
    (fields[#useCustomCenterSymbol] as RxBool).value = true;
    if (promoteToAnimatedIfCybernetic &&
        (fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>).value ==
            null) {
      setCenterVisualMode(NeomAmbientVisualMode.mandala);
    }
  }

  @override
  void selectOmSymbol() {
    (fields[#useCustomCenterSymbol] as RxBool).value = false;
  }

  @override
  void resetToCyberneticOm() => setCenterVisualMode(null);

  @override
  Future<List<Incienso>> recordedSessions() async => [];
  @override
  bool isFavorite(String id) => false;
  @override
  double get effectiveFrequency => fields[#currentFreq].value;
  @override
  Future<void> startRecording() async => fields[#isRecording].value = true;
  bool? lastApplyDetectedFrequency;
  @override
  Future<void> stopRecording({bool applyDetectedFrequency = true}) async {
    lastApplyDetectedFrequency = applyDetectedFrequency;
    fields[#isRecording].value = false;
  }

  @override
  void setFocusMode(bool value) => fields[#focusMode].value = value;
  @override
  Future<void> playStopPreview({bool stop = false}) async {
    fields[#playbackRequested].value =
        !stop && !fields[#playbackRequested].value;
    fields[#isPlaying].value = fields[#playbackRequested].value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.isGetter && fields.containsKey(invocation.memberName)) {
      return fields[invocation.memberName];
    }
    if (invocation.memberName == #userServiceImpl) return null;
    return super.noSuchMethod(invocation);
  }
}

void main() {
  Future<_WebController> mount(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    bool recording = false,
  }) async {
    final controller = _WebController();
    controller.fields[#isRecording].value = recording;
    Bind.put<NeomGeneratorController>(controller);
    Sint.addTranslations({'es': GeneratorEsTranslations.values});
    Sint.locale = const Locale('es');
    await tester.binding.setSurfaceSize(size);
    addTearDown(() async {
      await Bind.delete<NeomGeneratorController>(force: true);
      controller.painterEngine.dispose();
      Sint.clearTranslations();
      Sint.locale = null;
      await tester.binding.setSurfaceSize(null);
    });
    await tester.pumpWidget(
      SintMaterialApp(
        theme: ThemeData.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: NeomGeneratorWebPage(controller: controller),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1));
    return controller;
  }

  for (final size in [
    const Size(1440, 900),
    const Size(1366, 768),
    const Size(1280, 720),
  ]) {
    for (final recording in [false, true]) {
      testWidgets(
        'voice, playback and complete scope fit $size recording=$recording',
        (tester) async {
          await mount(tester, size, recording: recording);
          expect(tester.takeException(), isNull);
          final voice = find.byKey(const ValueKey('chamber-web-voice'));
          final scope = find.byKey(const ValueKey('chamber-web-oscilloscope'));
          final play = find.byType(ChamberPlaybackButton);
          final dial = find.byKey(const ValueKey('chamber-web-dial'));
          expect(voice.hitTestable(), findsOneWidget);
          expect(play.hitTestable(), findsOneWidget);
          expect(scope.hitTestable(), findsOneWidget);
          expect(tester.getRect(dial).top, lessThan(120));
          expect(
            tester.getRect(voice).top,
            greaterThanOrEqualTo(tester.getRect(dial).bottom),
          );
          // Oscilloscope sits in the Left Column so the Center Dial claims the full hero stage.
          expect(
            tester.getRect(scope).right,
            lessThanOrEqualTo(tester.getRect(dial).left + 12),
          );
          expect(tester.getSize(play).shortestSide, greaterThanOrEqualTo(48));
          expect(tester.getSize(voice).shortestSide, greaterThanOrEqualTo(48));
          expect(tester.getSize(dial).height, greaterThanOrEqualTo(280));
          expect(tester.getSize(dial).height, lessThanOrEqualTo(580));
          // Dial and center mic are horizontally centered inside the primary scroll column.
          final scrollRect = tester.getRect(
            find.byKey(const ValueKey('chamber-web-primary-scroll')),
          );
          final dialRect = tester.getRect(dial);
          expect(
            (dialRect.center.dx - scrollRect.center.dx).abs(),
            lessThanOrEqualTo(4.0),
          );
          expect(
            (tester.getRect(voice).center.dx - scrollRect.center.dx).abs(),
            lessThanOrEqualTo(4.0),
          );
          expect(
            tester
                .widgetList<ChamberFrequencyControl>(
                  find.byType(ChamberFrequencyControl),
                )
                .every((control) => control.compact),
            isTrue,
          );
          // All exact octave choices remain available through the dropdown.
          expect(find.byType(ChamberOctaveControl), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }

  testWidgets(
    'large text remains scrollable without overflow or lost controls',
    (tester) async {
      await mount(tester, const Size(1100, 800), textScale: 2);
      expect(tester.takeException(), isNull);
      final scope = find.byKey(const ValueKey('chamber-web-oscilloscope'));
      await tester.ensureVisible(scope);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final options = find.byKey(const ValueKey('chamber-practice-options'));
      await tester.ensureVisible(options);
      expect(options.hitTestable(), findsOneWidget);
      expect(find.byType(ChamberPlaybackButton), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('top voice action starts and stops detection without scrolling', (
    tester,
  ) async {
    final controller = await mount(tester, const Size(1280, 720));
    final voice = find.byKey(const ValueKey('chamber-web-voice'));
    await tester.tap(voice);
    await tester.pump();
    expect(controller.isRecording.value, isTrue);
    expect(voice.hitTestable(), findsOneWidget);
    await tester.tap(voice);
    await tester.pump();
    expect(controller.isRecording.value, isFalse);
    expect(controller.lastApplyDetectedFrequency, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'live perimeter waves and oscilloscope keep animating under OS reduced motion',
    (tester) async {
      final controller = _WebController();
      controller.fields[#isPlaying].value = true;
      controller.fields[#playbackRequested].value = true;
      Bind.put<NeomGeneratorController>(controller);
      Sint.addTranslations({'es': GeneratorEsTranslations.values});
      Sint.locale = const Locale('es');
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() async {
        await Bind.delete<NeomGeneratorController>(force: true);
        controller.painterEngine.dispose();
        Sint.clearTranslations();
        Sint.locale = null;
        await tester.binding.setSurfaceSize(null);
      });
      await tester.pumpWidget(
        SintMaterialApp(
          theme: ThemeData.dark(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(1440, 900),
              disableAnimations: true,
            ),
            child: NeomGeneratorWebPage(controller: controller),
          ),
        ),
      );
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final perimeter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PerimeterWavePainter>()
          .first;
      expect(perimeter.clock, isNotNull);
      expect(perimeter.clock!.isAnimating, isTrue);
      expect(perimeter.clock!.elapsed, greaterThan(Duration.zero));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'AppBar Ajustes consolidates Circuit/Perimeter waves and dial has Fullscreen 3D button on right',
    (tester) async {
      final controller = await mount(tester, const Size(1440, 900));
      final dial = find.byKey(const ValueKey('chamber-web-dial'));
      final fsBtn = find.byKey(const ValueKey('chamber-dial-fullscreen-living'));
      expect(fsBtn.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(fsBtn).left,
        greaterThan(tester.getRect(dial).center.dx),
      );

      final settingsBtn = find.byKey(const ValueKey('chamber-web-settings-button'));
      expect(settingsBtn.hitTestable(), findsOneWidget);
      await tester.tap(settingsBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.byKey(const ValueKey('chamber-setting-circuit-wave')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('chamber-setting-perimeter-wave')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('chamber-setting-auto-omming')),
        findsOneWidget,
      );

      // Toggle Circuit Wave inside Ajustes
      expect(controller.showCircuitWave.value, isTrue);
      final circuitSwitch = find.descendant(
        of: find.byKey(const ValueKey('chamber-setting-circuit-wave')),
        matching: find.byType(Switch),
      );
      await tester.tap(circuitSwitch);
      await tester.pump();
      expect(controller.showCircuitWave.value, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Web dashboard fits without scrolling on 1440x900 and shows inline right experiences + 2-tab left deck',
    (tester) async {
      await mount(tester, const Size(1440, 900));
      expect(tester.takeException(), isNull);

      // Right column shows live inline experiences immediately without extra navigation.
      final inlineExp = find.byKey(
        const ValueKey('chamber-web-inline-experiences'),
      );
      expect(inlineExp.hitTestable(), findsOneWidget);
      expect(find.text('Espacio 3D'), findsWidgets);
      expect(find.text('NeuroFlocking'), findsOneWidget);

      // Bottom-most center action bar fits completely inside the 900px viewport (zero slide-down).
      final actions = find.byKey(const ValueKey('chamber-web-primary-actions'));
      expect(actions.hitTestable(), findsOneWidget);
      expect(tester.getRect(actions).bottom, lessThanOrEqualTo(900.0));

      // Left minimalist 2-tab deck switches cleanly between Sonido and Práctica.
      final practiceTab = find.byKey(const ValueKey('chamber-deck-tab-practice'));
      expect(practiceTab.hitTestable(), findsOneWidget);
      await tester.tap(practiceTab);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('INCIENSOS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Center Portal switches live between Cybernetic OM, visual animations, and custom Chakra symbols right inside Cámara Neom',
    (tester) async {
      final controller = await mount(tester, const Size(1440, 900));

      // Center dial is now prominent (> 450px on 1440x900) with Timeline CTA (no redundant Web Experiencias CTA).
      expect(
        tester.getSize(find.byKey(const ValueKey('chamber-web-dial'))).height,
        greaterThan(450),
      );
      expect(
        find.byKey(const ValueKey('chamber-web-experiences-cta')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('chamber-web-timeline-cta')).hitTestable(),
        findsOneWidget,
      );

      // Starts in Cybernetic OM template with OM chip first & selected by default.
      expect(find.byKey(const ValueKey('portal-symbol-om-default')), findsOneWidget);
      expect(find.text('ॐ Cibernético'), findsWidgets);
      expect(
        tester
            .widget<ChamberPlaybackButton>(find.byType(ChamberPlaybackButton))
            .symbolGlyph,
        isNull,
      );

      // Cycle center visual with right chevron on the dial -> Espacio 3D.
      await tester.tap(find.byKey(const ValueKey('chamber-dial-next-visual')));
      await tester.pump();
      expect(
        (controller.fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>)
            .value,
        NeomAmbientVisualMode.spatial3d,
      );

      // Pick a custom Chakra symbol (Root Chakra LAM) from the right panel ->
      // replaces center OM with glowing 'लं' and chakra color palette!
      await tester.tap(
        find.byKey(
          ValueKey('portal-symbol-${NeomSoundscapeCatalog.rootChakraLam.id}'),
        ),
      );
      await tester.pump();
      final centerBtn = tester.widget<ChamberPlaybackButton>(
        find.byType(ChamberPlaybackButton),
      );
      expect(
        centerBtn.symbolGlyph,
        NeomSoundscapeCatalog.rootChakraLam.centerGlyph,
      );
      expect(centerBtn.accentColor, isNotNull);

      // Tap OM symbol chip -> restores OM glyph while keeping Espacio 3D active!
      await tester.tap(find.byKey(const ValueKey('portal-symbol-om-default')));
      await tester.pump();
      expect(
        tester
            .widget<ChamberPlaybackButton>(find.byType(ChamberPlaybackButton))
            .symbolGlyph,
        isNull,
      );
      expect(
        (controller.fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>)
            .value,
        NeomAmbientVisualMode.spatial3d,
      );

      // Tap Cybernetic scene pill -> restores iconic OM template.
      await tester.tap(find.byKey(const ValueKey('portal-scene-cybernetic')));
      await tester.pump();
      expect(
        (controller.fields[#centerVisualMode] as Rxn<NeomAmbientVisualMode>)
            .value,
        isNull,
      );

      // Stopping a session >= 10s opens the exclusive "Compartir tu sesión"
      // composer with live verified achievement card preview, feeling chips,
      // and session note input.
      controller.fields[#isPlaying].value = true;
      controller.fields[#playbackRequested].value = true;
      controller.fields[#sessionElapsed] = const Duration(seconds: 45);
      await tester.pump();
      await tester.tap(find.byType(ChamberPlaybackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byKey(const ValueKey('chamber-post-session-timeline-invite')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('chamber-invite-explore-timeline')),
        findsOneWidget,
      );
      expect(find.text('Compartir tu sesión'), findsOneWidget);
      expect(find.text('Explorar el Timeline →'), findsNothing);
      expect(find.byKey(const ValueKey('neom-session-post-card')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('neom-session-achievements')),
        findsOneWidget,
      );

      // Capturing feeling + note updates the live card preview cleanly.
      await tester.tap(find.text('✨ En paz'));
      await tester.enterText(
        find.byKey(const ValueKey('chamber-session-note-input')),
        'Mucha calma con 432 Hz',
      );
      await tester.pump();
      expect(find.text('Mucha calma con 432 Hz'), findsWidgets);

      // Verify NeomSessionPostData JSON codec & achievements round-trip cleanly.
      final sample = NeomSessionPostData(
        durationSeconds: 360,
        frequencyHz: 432.0,
        beatHz: 6.0,
        musicalNote: 'A4 · La4',
        neuroState: 'calm',
        coherencePercent: 92,
        omCount: 12,
        ommingSeconds: 95,
        ommingPercent: 26,
        vocalHarmonyPercent: 86,
        breathCycles: 14,
        symbolGlyph: '👁',
        visualScene: 'Mandala',
        soundLayers: const ['ॐ AUM', 'Tanpura 3:2'],
        achievements: NeomSessionPostData.computeAchievements(
          durationSeconds: 360,
          frequencyHz: 432.0,
          beatHz: 6.0,
          coherencePercent: 92,
          omCount: 12,
          ommingSeconds: 95,
          vocalHarmonyPercent: 86,
          breathCycles: 14,
          soundLayers: const ['ॐ AUM', 'Tanpura 3:2'],
        ),
        note: 'Excelente práctica',
        feelingAfter: '✨ En paz',
      );
      final parsed = NeomSessionPostData.tryParse(sample.toJsonString());
      expect(parsed, isNotNull);
      expect(parsed!.omCount, 12);
      expect(parsed.achievements, contains('om_master'));
      expect(parsed.achievements, contains('harmonic_voice'));
      expect(parsed.achievements, contains('deep_practice'));

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Fullscreen Immersion Mode removes scientific chrome, exposes Om symbol toggle, live Hz/Mic/Beat tuner, and keeps audio uninterrupted',
    (tester) async {
      final controller = await mount(tester, const Size(1440, 900));
      controller.fields[#isPlaying].value = true;
      controller.fields[#playbackRequested].value = true;
      await tester.pump();

      // Studio displays "Inmersión" (not "Cinema"), 6 sound layers, 1-tap templates, and new living visuals.
      expect(find.text('Inmersión'), findsWidgets);
      expect(find.text('Cinema'), findsNothing);
      expect(find.byKey(const ValueKey('portal-template-tpl-calma-432')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-auto-journey-toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-sacredGeometry')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-aurora')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-waterRipples')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-cosmicNebula')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-harmonicTunnel')), findsOneWidget);
      expect(find.byKey(const ValueKey('portal-scene-neuralConstellation')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-layer-harmonic')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-layer-pulse')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-layer-sparkle')), findsOneWidget);

      // Tap fullscreen Immersion button on the dial.
      await tester.tap(find.byKey(const ValueKey('chamber-dial-fullscreen-living')));
      await tester.pump();

      // Immersion Mode is active: zero scientific panels, but Hz/Mic/Beat tuner, Auto-Journey & Om toggle work!
      expect(find.byKey(const ValueKey('chamber-cinema-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-cinema-auto-journey')), findsOneWidget);

      // Verify all 6 new built-in reactive visuals render cleanly inside Immersion!
      for (final mode in const [
        NeomAmbientVisualMode.sacredGeometry,
        NeomAmbientVisualMode.aurora,
        NeomAmbientVisualMode.waterRipples,
        NeomAmbientVisualMode.cosmicNebula,
        NeomAmbientVisualMode.harmonicTunnel,
        NeomAmbientVisualMode.neuralConstellation,
      ]) {
        controller.setCenterVisualMode(mode);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'Mode $mode rendered cleanly');
      }
      expect(
        find.byKey(const ValueKey('chamber-cinema-center-symbol')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('chamber-cinema-tuner')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-cinema-root-freq')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-cinema-voice')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-cinema-beat-freq')), findsOneWidget);
      expect(find.byKey(const ValueKey('chamber-cinema-scenes-bar')), findsOneWidget);

      // Verify 4-tier pyramid geometry at the bottom:
      // Top bar keeps Mixer (left) and Salir (right), while bottom stacks:
      // Tier 1 (Tuner) -> Tier 2 (Symbols) -> Tier 3 (Sound Layers + Play) -> Tier 4 (Visual Scenes).
      final mixerRect = tester.getRect(
        find.byKey(const ValueKey('chamber-cinema-mixer-toggle')),
      );
      final exitRect = tester.getRect(
        find.byKey(const ValueKey('chamber-cinema-exit')),
      );
      final tunerRect = tester.getRect(
        find.byKey(const ValueKey('chamber-cinema-tuner')),
      );
      final symbolRect = tester.getRect(
        find.byKey(const ValueKey('cinema-symbol-om')),
      );
      final playRect = tester.getRect(
        find.byKey(const ValueKey('chamber-cinema-play-toggle')),
      );
      final scenesBarRect = tester.getRect(
        find.byKey(const ValueKey('chamber-cinema-scenes-bar')),
      );
      final mandalaSceneRect = tester.getRect(
        find.byKey(const ValueKey('cinema-scene-mandala')),
      );
      expect(mixerRect.top, lessThan(80));
      expect(exitRect.top, lessThan(80));
      expect(tunerRect.bottom, lessThan(symbolRect.top));
      expect(symbolRect.bottom, lessThan(playRect.top));
      expect(playRect.bottom, lessThan(mandalaSceneRect.top));
      expect(scenesBarRect.bottom, lessThanOrEqualTo(900));
      expect(scenesBarRect.width, greaterThan(tunerRect.width));

      expect(find.byKey(const ValueKey('chamber-web-oscilloscope')), findsNothing);
      expect(find.byType(ChamberOctaveControl), findsNothing);
      expect(find.text('LISSAJOUS'), findsNothing);
      expect(controller.isPlaying.value, isTrue);

      // Tapping the Om toggle hides and restores the center symbol.
      await tester.tap(find.byKey(const ValueKey('chamber-cinema-toggle-symbol')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('chamber-cinema-center-symbol')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('chamber-cinema-toggle-symbol')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('chamber-cinema-center-symbol')),
        findsOneWidget,
      );

      // Tapping the Mic inside Immersion activates live voice frequency capture.
      await tester.tap(find.byKey(const ValueKey('chamber-cinema-voice')));
      await tester.pump();
      expect(controller.isRecording.value, isTrue);
      await tester.tap(find.byKey(const ValueKey('chamber-cinema-voice')));
      await tester.pump();
      expect(controller.isRecording.value, isFalse);

      // Exit Immersion restores full studio cleanly without stopping audio.
      await tester.tap(find.byKey(const ValueKey('chamber-cinema-exit')));
      await tester.pump();
      expect(find.byKey(const ValueKey('chamber-cinema-view')), findsNothing);
      expect(find.byKey(const ValueKey('chamber-web-dial')), findsOneWidget);
      expect(controller.isPlaying.value, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
