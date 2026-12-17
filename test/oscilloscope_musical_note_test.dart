import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_core/domain/use_cases/neom_audio_visual_signal.dart';
import 'package:neom_generator/engine/neom_frequency_painter_engine.dart';
import 'package:neom_generator/ui/oscilloscope/neom_oscilloscope_controller.dart';
import 'package:neom_generator/ui/oscilloscope/neom_oscilloscope_fullscreen_page.dart';
import 'package:neom_generator/ui/widgets/oscilloscope_note_badge.dart';
import 'package:neom_generator/utils/musical_note_helper.dart';
import 'package:sint/sint.dart';

void main() {
  group('MusicalNoteHelper.fromFrequency', () {
    test('maps standard concert pitch A4=440 Hz with 0 cents', () {
      final match = MusicalNoteHelper.fromFrequency(440.0);
      expect(match, isNotNull);
      expect(match!.label, 'A4');
      expect(match.solfegeLabel, 'La4');
      expect(match.bilingualLabel, 'A4 · La4');
      expect(match.midiNumber, 69);
      expect(match.cents, closeTo(0.0, 0.01));
      expect(match.isInTune, isTrue);
      expect(match.formattedCents, '0¢');
      expect(match.periodMs, closeTo(1000.0 / 440.0, 1e-4));
      expect(match.wavelengthCm, closeTo(34300.0 / 440.0, 1e-2));
    });

    test('computes -31.8 cents for 432 Hz at A4=440 and 0 cents at A4=432', () {
      final at440 = MusicalNoteHelper.fromFrequency(432.0);
      expect(at440, isNotNull);
      expect(at440!.label, 'A4');
      expect(at440.solfegeLabel, 'La4');
      expect(at440.cents, closeTo(-31.77, 0.05));
      expect(at440.formattedCents, '-32¢');
      expect(at440.isInTune, isFalse);

      final at432 = MusicalNoteHelper.fromFrequency(
        432.0,
        a4ReferenceHz: MusicalNoteHelper.verdiA4,
      );
      expect(at432, isNotNull);
      expect(at432!.label, 'A4');
      expect(at432.cents, closeTo(0.0, 0.01));
      expect(at432.formattedCents, '0¢');
      expect(at432.isInTune, isTrue);
    });

    test('maps common Solfeggio and equal-temperament pitches accurately', () {
      final c4 = MusicalNoteHelper.fromFrequency(261.6256);
      expect(c4?.label, 'C4');
      expect(c4?.solfegeLabel, 'Do4');
      expect(c4?.isInTune, isTrue);

      final hz528 = MusicalNoteHelper.fromFrequency(528.0);
      expect(hz528?.label, 'C5');
      expect(hz528?.solfegeLabel, 'Do5');
      expect(hz528?.cents, closeTo(15.67, 0.05));
      expect(hz528?.formattedCents, '+16¢');

      final hz174 = MusicalNoteHelper.fromFrequency(174.0);
      expect(hz174?.label, 'F3');
      expect(hz174?.solfegeLabel, 'Fa3');
      expect(hz174?.cents, closeTo(-6.08, 0.1));
    });

    test('returns null on invalid or sub-MIDI frequencies', () {
      expect(MusicalNoteHelper.fromFrequency(0), isNull);
      expect(MusicalNoteHelper.fromFrequency(-200), isNull);
      expect(MusicalNoteHelper.fromFrequency(double.nan), isNull);
      expect(MusicalNoteHelper.fromFrequency(double.infinity), isNull);
      expect(MusicalNoteHelper.fromFrequency(7.83), isNull);
    });
  });

  group('Ring buffer unwrapping, stereo traces, and trigger lock', () {
    test('copyOrderedSamples eliminates the circular-buffer seam', () {
      final engine = NeomFrequencyPainterEngine();
      addTearDown(engine.dispose);

      // Push 700 linearly increasing samples (wraps past 512)
      const total = 700;
      for (var i = 0; i < total; i++) {
        final v = (i / total) * 2.0 - 1.0;
        engine.pushSample(v, left: v, right: -v);
      }

      final ordered = engine.copyOrderedSamples();
      final orderedL = engine.copyOrderedLeftSamples();
      final orderedR = engine.copyOrderedRightSamples();

      expect(ordered.length, NeomFrequencyPainterEngine.bufferSize);
      expect(engine.hasStereoSamples, isTrue);

      // Chronologically ordered samples must be strictly increasing with no jump.
      for (var i = 1; i < ordered.length; i++) {
        expect(ordered[i], greaterThan(ordered[i - 1]));
        expect(orderedL[i], closeTo(ordered[i], 1e-9));
        expect(orderedR[i], closeTo(-ordered[i], 1e-9));
      }
    });

    test('findRisingZeroCrossing locks onto an upward zero transition', () {
      const len = 512;
      const visible = 256;
      // Arbitrary non-zero starting phase so index 0 is NOT at zero-crossing.
      final sine = List<double>.generate(
        len,
        (i) => math.sin(0.9 + 2 * math.pi * 432.0 * i / 44100.0),
      );

      final start = MusicalNoteHelper.findRisingZeroCrossing(sine, visible);
      expect(start, greaterThanOrEqualTo(1));
      expect(start + visible, lessThanOrEqualTo(len));
      expect(sine[start - 1], lessThanOrEqualTo(0.0));
      expect(sine[start], greaterThan(0.0));
    });

    test('computeMetrics returns accurate RMS, peak, and dBFS', () {
      final sine = List<double>.generate(
        512,
        (i) => 0.5 * math.sin(2 * math.pi * 4 * i / 512),
      );
      final metrics = MusicalNoteHelper.computeMetrics(sine);
      expect(metrics.hasSignal, isTrue);
      expect(metrics.peak, closeTo(0.5, 0.01));
      expect(metrics.rms, closeTo(0.5 / math.sqrt2, 0.01));
      expect(metrics.dbfs, closeTo(-9.03, 0.2));

      final silent = MusicalNoteHelper.computeMetrics(List.filled(64, 0.0));
      expect(silent.hasSignal, isFalse);
      expect(silent.dbfs, -60.0);
    });
  });

  group('NeomOscilloscopeFullscreenPage widget', () {
    NeomFrequencyPainterEngine buildLiveEngine() {
      final engine = NeomFrequencyPainterEngine();
      engine.audioSessionReader = () => const NeomAudioSessionSnapshot(
            isPlaying: true,
            leftHz: 432.0,
            rightHz: 438.0,
            level: 0.35,
          );
      for (var i = 0; i < 600; i++) {
        final l = 0.5 * math.sin(2 * math.pi * 432.0 * i / 44100.0);
        final r = 0.5 * math.sin(2 * math.pi * 438.0 * i / 44100.0);
        engine.pushSample((l + r) * 0.5, left: l, right: r);
      }
      return engine;
    }

    tearDown(() {
      if (Sint.isRegistered<NeomOscilloscopeController>()) {
        Sint.delete<NeomOscilloscopeController>(force: true);
      }
    });

    testWidgets(
      'displays nearest note, toggles A4=440/432, TRIG and L/R without overflow',
      (tester) async {
        final engine = buildLiveEngine();
        addTearDown(engine.dispose);

        final controller = NeomOscilloscopeController(initialEngine: engine);
        Sint.put<NeomOscilloscopeController>(controller);

        for (final size in const [Size(568, 320), Size(1280, 720)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            const MaterialApp(
              home: NeomOscilloscopeFullscreenPage(),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.takeException(), isNull);
          expect(find.text('A4'), findsOneWidget);
          expect(find.text('La4'), findsOneWidget);
          expect(find.text('-32¢'), findsOneWidget);
          expect(find.text('A4=440'), findsOneWidget);
          expect(find.textContaining('Δ 6.0 Hz · Theta'), findsOneWidget);

          // Toggle A4 reference to 432 Hz -> 432 Hz becomes 0¢ without pausing
          await tester.tap(find.byKey(const ValueKey('osc-a4-ref-toggle')));
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('A4=432'), findsOneWidget);
          expect(find.text('0¢'), findsOneWidget);
          expect(controller.isPaused.value, isFalse);

          // Reset reference back to 440 Hz for next viewport iteration
          await tester.tap(find.byKey(const ValueKey('osc-a4-ref-toggle')));
          await tester.pump(const Duration(milliseconds: 50));

          // Toggle TRIG and Dual L/R modes
          await tester.tap(find.byKey(const ValueKey('osc-trigger-toggle')));
          await tester.pump(const Duration(milliseconds: 50));
          expect(controller.triggerLock.value, isFalse);

          await tester.tap(find.byKey(const ValueKey('osc-dual-toggle')));
          await tester.pump(const Duration(milliseconds: 50));
          expect(controller.dualChannel.value, isTrue);
          expect(find.text('L/R'), findsOneWidget);

          // Restore defaults
          await tester.tap(find.byKey(const ValueKey('osc-trigger-toggle')));
          await tester.tap(find.byKey(const ValueKey('osc-dual-toggle')));
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.takeException(), isNull);
        }

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets('OscilloscopeNoteBadge renders cleanly at narrow width & 2x scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
              child: SizedBox(
                width: 220,
                child: OscilloscopeNoteBadge(
                  frequencyHz: 432.0,
                  beatHz: 7.83,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('A4'), findsOneWidget);
      expect(find.text('La4'), findsOneWidget);
      expect(find.text('-32¢'), findsOneWidget);
    });
  });
}
