import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_generator/domain/models/neom_stage_state.dart';
import 'package:neom_generator/ui/stage/neom_stage_qr_card.dart';
import 'package:neom_generator/ui/stage/neom_stage_receiver_page.dart';
import 'package:neom_generator/ui/widgets/cyberneom_neo_om_icon.dart';

void main() {
  group('NeomStageState model & URL codec', () {
    test('generates unambiguous 6-char uppercase codes and validates safely', () {
      final rng = Random(42);
      final code = NeomStageState.generateCode(random: rng);
      expect(code.length, 6);
      expect(NeomStageState.isValidCode(code), isTrue);
      expect(RegExp(r'^[A-Z0-9]{6}$').hasMatch(code), isTrue);
      expect(code.contains('0'), isFalse);
      expect(code.contains('O'), isFalse);
      expect(code.contains('1'), isFalse);
      expect(code.contains('I'), isFalse);
      expect(code.contains('L'), isFalse);

      expect(NeomStageState.sanitizeCode('  neom-42! '), 'NEOM42');
      expect(NeomStageState.isValidCode('AB'), isFalse);
      expect(NeomStageState.isValidCode('NEOM42'), isTrue);
    });

    test('serializes exact 18 keys matching Firestore rules and round-trips', () {
      const state = NeomStageState(
        code: 'NEOM42',
        hostUid: 'uid-host-123',
        epochMs: 1700000000000,
        updatedAtMs: 1700000005000,
        sequence: 7,
        playing: true,
        rootHz: 528.0,
        beatHz: 7.83,
        visualMode: 'aurora',
        symbolPresetId: 'soundscape-heart-yam',
        useCustomSymbol: true,
        autoJourney: true,
        promoEnabled: true,
        promoLabel: 'Escanea en vivo',
        promoUrl: 'https://cyberneom.xyz',
        layoutMode: 'mural',
        tileCount: 3,
        layers: <String, bool>{
          'omming': true,
          'air': false,
          'instrument': true,
          'harmonic': false,
          'pulse': false,
          'sparkle': true,
        },
      );

      final map = state.toMap();
      expect(map.keys.toSet(), <String>{
        'code',
        'hostUid',
        'epochMs',
        'updatedAtMs',
        'sequence',
        'playing',
        'rootHz',
        'beatHz',
        'visualMode',
        'symbolPresetId',
        'useCustomSymbol',
        'autoJourney',
        'promoEnabled',
        'promoLabel',
        'promoUrl',
        'layoutMode',
        'tileCount',
        'layers',
      });

      final decoded = NeomStageState.tryFromMap(map);
      expect(decoded, isNotNull);
      expect(decoded!.code, 'NEOM42');
      expect(decoded.hostUid, 'uid-host-123');
      expect(decoded.rootHz, closeTo(528.0, 0.001));
      expect(decoded.beatHz, closeTo(7.83, 0.001));
      expect(decoded.visualMode, 'aurora');
      expect(decoded.layoutMode, 'mural');
      expect(decoded.tileCount, 3);
      expect(decoded.layers['omming'], isTrue);
      expect(decoded.layers['sparkle'], isTrue);
      expect(decoded.layers['air'], isFalse);
    });

    test('computes deterministic shared phase clock and formats stage URLs', () {
      const state = NeomStageState(
        code: 'SYNC99',
        epochMs: 1000000,
        updatedAtMs: 1005000,
        rootHz: 432.0,
        beatHz: 6.0,
      );

      expect(state.computeSynchronizedTimeSeconds(1002500), closeTo(2.5, 0.0001));
      expect(state.computeSynchronizedTimeSeconds(999000), 0.0);
      expect(state.brainwaveBandLabel('es'), 'Theta');

      final muralUrl = NeomStageState.buildStageUrl(
        baseOrigin: 'https://cyberneom.xyz/',
        code: 'sync-99',
        role: NeomStageRole.mural,
        tileIndex: 1,
        tileCount: 3,
        promo: true,
      );
      expect(muralUrl, contains('https://cyberneom.xyz/stage?'));
      expect(muralUrl, contains('code=SYNC99'));
      expect(muralUrl, contains('role=mural'));
      expect(muralUrl, contains('tile=1'));
      expect(muralUrl, contains('tiles=3'));
      expect(muralUrl, contains('promo=1'));

      final kioskUrl = NeomStageState.buildStageUrl(
        baseOrigin: 'https://cyberneom.xyz',
        promo: true,
        kiosk: true,
      );
      expect(kioskUrl, contains('kiosk=1'));
      expect(kioskUrl, contains('promo=1'));
    });
  });

  group('NeomStageReceiverPage & Neo-OM V12 rendering', () {
    testWidgets('renders lobby pairing card and enters autonomous Kiosk mode', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: NeomStageReceiverPage(enableNetworkSync: false),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('neom-stage-lobby-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('neom-stage-kiosk-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('neom-stage-kiosk-btn')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const ValueKey('neom-stage-lobby-card')), findsNothing);
      expect(find.byKey(const ValueKey('neom-stage-immersion-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('neom-stage-promo-overlay')), findsOneWidget);
      expect(find.byType(CyberneomNeoOmIcon), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders Immersion, Telemetry (with musical note), and Mural roles', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final syncedState = NeomStageState(
        code: 'NEOM88',
        epochMs: DateTime.now().millisecondsSinceEpoch - 5000,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        playing: true,
        rootHz: 440.0,
        beatHz: 6.0,
        visualMode: 'aurora',
        promoEnabled: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: NeomStageReceiverPage(
            initialCode: 'NEOM88',
            initialRole: NeomStageRole.immersion,
            initialStageState: syncedState,
            enableNetworkSync: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      // Immersion role
      expect(find.byKey(const ValueKey('neom-stage-immersion-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('neom-stage-center-neo-om')), findsOneWidget);
      expect(find.byType(NeomStageQrCode), findsOneWidget);

      // Switch to Telemetry role and verify musical note (A4 · La4)
      await tester.tap(find.byKey(const ValueKey('neom-stage-role-telemetry')));
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byKey(const ValueKey('neom-stage-telemetry-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('neom-stage-telemetry-note')), findsOneWidget);
      expect(find.textContaining('A4 · La4'), findsOneWidget);

      // Switch to Panoramic Mural role and cycle tile
      await tester.tap(find.byKey(const ValueKey('neom-stage-role-mural')));
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byKey(const ValueKey('neom-stage-mural-view')), findsOneWidget);
      expect(find.byKey(const ValueKey('neom-stage-tile-cycle')), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('neom-stage-tile-cycle')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('2/2'), findsOneWidget);

      // Toggle promotional QR off and verify overlay hides cleanly
      await tester.tap(find.byKey(const ValueKey('neom-stage-toggle-qr')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byKey(const ValueKey('neom-stage-promo-overlay')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
