import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/ui/theme/app_theme.dart';
import 'package:neom_commons/utils/auth_guard.dart';
import 'package:neom_commons/utils/constants/translations/app_translation_constants.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../utils/constants/generator_translation_constants.dart';
import '../../utils/constants/neom_generator_constants.dart';
import '../../utils/enums/neom_numeric_target.dart';
import '../neom_generator_controller.dart';
import '../painters/circuit_wave_painter.dart';
import '../painters/frequency_painter.dart';
import '../painters/lissajous_3d_painter.dart';
import '../painters/lissajous_painter.dart';
import '../painters/mic_waveform_painter.dart';
import '../painters/neom_binaural_beat_painter.dart';
import '../painters/oscilloscope_painter.dart';
import '../painters/perimeter_wave_painter.dart';
import '../panels/neom_breath_control_panel.dart';
import '../panels/neom_modulation_control_panel.dart';
import '../panels/neom_neuro_state_control_panel.dart';
import '../panels/neom_spatial_control_panel.dart';
import '../stage/neom_stage_control_sheet.dart';
import '../widgets/camara_neom_tutorial.dart';
import '../widgets/chamber_catalog_modal.dart';
import '../widgets/chamber_center_portal.dart';
import '../widgets/chamber_cinema_view.dart';
import '../widgets/chamber_controls.dart';
import '../widgets/chamber_inline_experiences_panel.dart';
import '../widgets/chamber_post_session_invite_dialog.dart';
import '../widgets/chamber_practice_tools.dart';
import '../widgets/chamber_propiarmonia_and_experiences_bar.dart';
import '../widgets/chamber_settings_sheet.dart';
import '../widgets/generator_widgets.dart';
import '../widgets/neom_burning_incense_widget.dart';
import '../widgets/oscilloscope_note_badge.dart';
import '../widgets/signal_paint.dart';
import '../widgets/visual_animation.dart';

/// Web dashboard layout for the Neom Chamber (Cámara Neom).
///
/// Keeps voice, playback and the oscilloscope in the first viewport. Secondary
/// controls remain available in independently scrollable dashboard columns.
class NeomGeneratorWebPage extends StatelessWidget {
  final NeomGeneratorController controller;

  const NeomGeneratorWebPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (readCinemaMode(controller)) {
        return ChamberCinemaView(controller: controller);
      }
      final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
      return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: SintAppBar(
        title: GeneratorTranslationConstants.neomChamber.tr,
        centerTitle: true,
        leading: IconButton(
          tooltip: GeneratorTranslationConstants.homeKeepAudio.tr,
          icon: const Icon(Icons.home, color: Colors.white),
          onPressed: () {
            unawaited(controller.stopRecording(applyDetectedFrequency: false));
            Sint.offAllNamed(AppRouteConstants.home);
          },
        ),
        actions: [
          IconButton(
            tooltip: GeneratorTranslationConstants.chamberGuide.tr,
            icon: const Icon(Icons.help_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => CamaraNeomTutorial(
                onComplete: () => Sint.pop(),
              ),
            ),
          ),
          // Compact volume control in AppBar
          Obx(
            () => controller.focusMode.value
                ? const SizedBox.shrink()
                : SizedBox(
                    width: 140,
                    child: Row(
                      children: [
                        Icon(
                          Icons.volume_down,
                          size: 16,
                          color: controller.currentVol.value > 0
                              ? Colors.amber
                              : Colors.white24,
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 2,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 5,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 8,
                              ),
                              activeTrackColor: Colors.amber,
                              inactiveTrackColor: Colors.white12,
                              thumbColor: Colors.amber,
                            ),
                            child: Slider(
                              value: controller.currentVol.value,
                              min: 0.0,
                              max: 1.0,
                              onChanged: (val) => controller.setVolume(val),
                            ),
                          ),
                        ),
                        Text(
                          '${(controller.currentVol.value * 100).round()}',
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: 4),
          IconButton(
            key: const ValueKey('chamber-web-stage-button'),
            onPressed: () => showNeomStageControlSheet(context, controller),
            icon: const Icon(
              Icons.connected_tv_rounded,
              color: Color(0xFF38BDF8),
              size: 21,
            ),
            tooltip: (Sint.locale?.languageCode ?? 'es') == 'es'
                ? 'Pantallas · Stage Multipantalla'
                : 'Screens · Multi-Screen Stage',
          ),
          IconButton(
            key: const ValueKey('chamber-web-settings-button'),
            onPressed: () => showChamberSettingsSheet(context, controller),
            icon: const Icon(
              Icons.tune_rounded,
              color: Colors.white70,
              size: 21,
            ),
            tooltip: (Sint.locale?.languageCode ?? 'es') == 'es'
                ? 'Ajustes'
                : 'Settings',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: OutlinedButton.icon(
              key: const ValueKey('chamber-web-cinema-button'),
              onPressed: () => setCinemaModeSafe(controller, true),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64FFDA),
                backgroundColor: const Color(0xFF64FFDA).withValues(alpha: 0.12),
                side: BorderSide(
                  color: const Color(0xFF64FFDA).withValues(alpha: 0.52),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: largeText ? 8 : 10,
                  vertical: 4,
                ),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(
                Icons.fullscreen_rounded,
                color: Color(0xFF64FFDA),
                size: 16,
              ),
              label: largeText
                  ? const SizedBox.shrink()
                  : Text(
                      (Sint.locale?.languageCode ?? 'es') == 'es'
                          ? 'Inmersión'
                          : 'Immersion',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: OutlinedButton.icon(
              key: const ValueKey('chamber-web-timeline-cta'),
              onPressed: () {
                unawaited(
                  controller.stopRecording(applyDetectedFrequency: false),
                );
                Sint.offAllNamed(AppRouteConstants.home);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppColor.bondiBlue.withValues(alpha: 0.14),
                side: BorderSide(
                  color: AppColor.bondiBlue.withValues(alpha: 0.50),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: largeText ? 8 : 10,
                  vertical: 4,
                ),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(
                Icons.explore_rounded,
                color: Color(0xFF64FFDA),
                size: 15,
              ),
              label: largeText
                  ? const SizedBox.shrink()
                  : Text(
                      (Sint.locale?.languageCode ?? 'es') == 'es'
                          ? 'Inicio'
                          : 'Home',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          if (controller.userServiceImpl != null) ...[
            IconButton(
              onPressed: () => Sint.toNamed(AppRouteConstants.chamberPresets),
              icon: const Icon(
                Icons.library_music_outlined,
                color: Colors.white70,
                size: 22,
              ),
              tooltip: 'Presets',
            ),
            IconButton(
              onPressed: () async {
                AuthGuard.protect(context, () async {
                  if (controller.existsInChamber.value &&
                      !controller.isUpdate.value) {
                    await controller.removePreset(context);
                  } else {
                    showSaveDialog(context, controller);
                  }
                });
              },
              icon: const Icon(
                Icons.save_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
          ],
        ],
      ),
      body: Obx(
        () => controller.focusMode.value
            ? ChamberFocusView(controller: controller)
            : Container(
                decoration: AppTheme.appBoxDecoration,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Full-canvas living ambient projection behind the studio
                    // so Cámara Neom feels like an atmospheric meditation cinema.
                    ChamberCinemaBackdrop(
                      controller: controller,
                      opacity: 0.26,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                      child: LayoutBuilder(
                        builder: (context, outerConstraints) {
                          // Slim Left & Right columns (~1/3 narrower than before)
                          // so the centerpiece Portal claims maximum theater width.
                          final sideWidth = (outerConstraints.maxWidth * 0.175)
                              .clamp(218.0, 256.0);
                          return Obx(
                            () => CircuitWaveOverlay(
                              engine: controller.painterEngine,
                              isActive:
                                  controller.isPlaying.value &&
                                  controller.showCircuitWave.value,
                              respectReducedMotion: false,
                              primaryColor: AppColor.bondiBlue,
                              secondaryColor: Colors.purpleAccent,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // ═══ LEFT (~17.5%): Sound/Practice Deck + Oscilloscope + Lissajous 2D ═══
                                  SizedBox(
                                    width: sideWidth,
                                    child: _TheaterCurtain(
                                      dimmed: controller.isPlaying.value,
                                      child: Column(
                                        children: [
                                          Expanded(
                                            child: CircuitNode(
                                              child: _ChamberControlDeck(),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          KeyedSubtree(
                                            key: const ValueKey(
                                              'chamber-web-oscilloscope',
                                            ),
                                            child: _buildOscilloscopeCard(
                                              context,
                                              height: 92,
                                              compactHeader: sideWidth < 270,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Obx(
                                            () => PerimeterWaveWidget(
                                              isActive:
                                                  controller.isPlaying.value &&
                                                  controller
                                                      .showPerimeterWave
                                                      .value,
                                              respectReducedMotion: false,
                                              engine: controller.painterEngine,
                                              primaryColor: AppColor.bondiBlue,
                                              secondaryColor:
                                                  Colors.purpleAccent,
                                              amplitude: 4,
                                              strokeWidth: 1.0,
                                              child: _buildPanel(
                                                'LISSAJOUS',
                                                SizedBox(
                                                  height: 92,
                                                  child: _buildLissajous(
                                                    context,
                                                  ),
                                                ),
                                                compact: true,
                                                helpTooltip:
                                                    GeneratorTranslationConstants
                                                        .helpLissajous
                                                        .tr,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  // ═══ CENTER (~65%): Giant Centered Portal + Bottom Control Dock ═══
                                  Expanded(
                                    child: Obx(
                                      () => PerimeterWaveWidget(
                                        isActive:
                                            controller.isPlaying.value &&
                                            controller.showPerimeterWave.value,
                                        respectReducedMotion: false,
                                        engine: controller.painterEngine,
                                        primaryColor: AppColor.bondiBlue,
                                        secondaryColor: Colors.purpleAccent,
                                        amplitude: 7,
                                        strokeWidth: 1.4,
                                        child: _buildPrimaryDashboard(context),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  // ═══ RIGHT (~17.5%): Portal / Symbols / Sound Layers + Patrón Armónico 3D ═══
                                  SizedBox(
                                    width: sideWidth,
                                    child: _TheaterCurtain(
                                      dimmed: controller.isPlaying.value,
                                      child: Column(
                                        children: [
                                          Expanded(
                                            child: CircuitNode(
                                              child:
                                                  ChamberInlineExperiencesPanel(
                                                    controller: controller,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Obx(
                                            () => PerimeterWaveWidget(
                                              isActive:
                                                  controller.isPlaying.value &&
                                                  controller
                                                      .showPerimeterWave
                                                      .value,
                                              respectReducedMotion: false,
                                              engine: controller.painterEngine,
                                              primaryColor: Colors.purpleAccent,
                                              secondaryColor:
                                                  AppColor.bondiBlue,
                                              amplitude: 4,
                                              strokeWidth: 1.0,
                                              child: _buildPanel(
                                                GeneratorTranslationConstants
                                                    .lissajous
                                                    .tr,
                                                SizedBox(
                                                  height: 92,
                                                  child: Lissajous3DWidget(
                                                    engine:
                                                        controller
                                                            .painterEngine,
                                                    baseColor:
                                                        AppColor.getAccentColor(),
                                                    respectReducedMotion: false,
                                                  ),
                                                ),
                                                compact: true,
                                                helpTooltip:
                                                    GeneratorTranslationConstants
                                                        .helpLissajous
                                                        .tr,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
    });
  }

  Widget _buildPrimaryDashboard(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
        final pinBottomDock = !largeText && constraints.maxHeight >= 600;
        // Reserve ~215px for the clean bottom dock (Freq/Beat + Octave + Propiarmonía + Session)
        // so the Center Portal Dial centers prominently in the remaining hero space!
        final estimatedHeroH = (constraints.maxHeight - 224).clamp(300.0, 660.0);
        final dialSize = min(
          constraints.maxWidth * 0.88,
          pinBottomDock ? estimatedHeroH * 0.94 : constraints.maxHeight * 0.62,
        ).clamp(280.0, 560.0);

        final dialWidget = ChamberCenterPortalDial(
          controller: controller,
          size: dialSize,
          dialKey: const ValueKey('chamber-web-dial'),
          onPlayToggle: () async {
            final wasPlaying = controller.isPlaying.value;
            final elapsed = controller.sessionElapsed;
            await controller.playStopPreview();
            if (wasPlaying &&
                !controller.playbackRequested.value &&
                context.mounted) {
              await ChamberPostSessionInviteDialog.showIfEligible(
                context,
                controller,
                elapsed: elapsed,
              );
            }
          },
        );

        final bottomDock = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFrequencyDisplays(context),
            _buildMicWaveform(),
            const SizedBox(height: 4),
            _buildFrequencyPainter(),
            _buildBinauralBeatPainter(),
            const SizedBox(height: 5),
            _buildSlidersAndOctaveRow(context),
            NeomBurningIncenseWidget(controller: controller),
            ChamberPropiarmoniaBar(controller: controller, compact: true),
            const SizedBox(height: 5),
            Wrap(
              key: const ValueKey('chamber-web-primary-actions'),
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                ChamberPracticeClock(controller: controller, compact: true),
                ChamberPracticeToolbar(controller: controller, compact: true),
                _buildCompactStatusPill(),
              ],
            ),
          ],
        );

        return SingleChildScrollView(
          key: const ValueKey('chamber-web-primary-scroll'),
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: pinBottomDock
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 14).clamp(0.0, 2000.0),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ChamberFeedback(
                        playbackError: controller.playbackError.value,
                        saveError: controller.recordingSaveError.value,
                        onRetrySave: controller.retryPendingRecordings,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: dialWidget,
                      ),
                      bottomDock,
                    ],
                  ),
                )
              : Column(
                  children: [
                    ChamberFeedback(
                      playbackError: controller.playbackError.value,
                      saveError: controller.recordingSaveError.value,
                      onRetrySave: controller.retryPendingRecordings,
                    ),
                    dialWidget,
                    const SizedBox(height: 8),
                    bottomDock,
                  ],
                ),
        );
      },
    );
  }

  Widget _buildMicWaveform() => Obx(
    () => controller.isRecording.value
        ? Container(
            margin: const EdgeInsets.only(top: 6),
            height: 36,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(80),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.redAccent.withAlpha(90)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: MicWaveformPainter(
                      bars: controller.micWaveform.toList(),
                      color: Colors.redAccent.withAlpha(220),
                    ),
                    size: Size.infinite,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${controller.detectedFrequency.value.toStringAsFixed(1)} Hz',
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink(),
  );

  SizedBox _buildFrequencyPainter() {
    return SizedBox(
      height: 6,
      width: double.infinity,
      child: Obx(
        () => SignalPaint(
          active: controller.isPlaying.value,
          respectReducedMotion: false,
          builder: (repaint) => FrequencyPainter(
            engine: controller.painterEngine,
            repaint: repaint,
            color: AppColor.bondiBlue,
          ),
        ),
      ),
    );
  }

  SizedBox _buildBinauralBeatPainter() {
    return SizedBox(
      height: 6,
      width: double.infinity,
      child: Obx(() {
        final playing = controller.isPlaying.value;
        final beat = controller.currentBeat.value;
        final intensity = controller.modulationDepth.value.clamp(0.2, 1.0);
        return SignalPaint(
          active: playing,
          respectReducedMotion: false,
          builder: (repaint) => NeomBinauralBeatPainter(
            engine: controller.painterEngine,
            repaint: repaint,
            beatHz: beat,
            intensity: intensity,
            color: AppColor.bondiBlue,
          ),
        );
      }),
    );
  }

  /// Reusable panel container with title header.
  Widget _buildPanel(
    String title,
    Widget content, {
    String? helpTooltip,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (helpTooltip != null)
                Tooltip(
                  message: helpTooltip,
                  preferBelow: true,
                  showDuration: const Duration(seconds: 8),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Icon(
                      Icons.info_outline,
                      size: 13,
                      color: Colors.white24,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: compact ? 4 : 8),
          content,
        ],
      ),
    );
  }

  Widget _buildFrequencyDisplays(BuildContext context) => Obx(() {
    final rootFrequency = controller.currentFreq.value;
    final beatFrequency = controller.currentBeat.value;
    final selectedTarget = controller.activeNumericTarget.value;
    final voiceButton = _buildVoiceAndChamberRow();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          ChamberFrequencyControl(
            compact: true,
            label: AppTranslationConstants.rootFrequency.tr,
            value: rootFrequency,
            selected: selectedTarget == NeomNumericTarget.rootFrequency,
            onSelect: controller.selectRootFrequency,
            onSubmit: controller.setFrequencyFromText,
            onIncrease: () {
              controller.selectRootFrequency();
              controller.increaseSelected();
            },
            onDecrease: () {
              controller.selectRootFrequency();
              controller.decreaseSelected();
            },
            onStepIncrease: (step) {
              controller.selectRootFrequency();
              controller.increaseSelected(step: step);
            },
            onStepDecrease: (step) {
              controller.selectRootFrequency();
              controller.decreaseSelected(step: step);
            },
          ),
          ChamberFrequencyControl(
            compact: true,
            allowLargeHoldStep: false,
            label: AppTranslationConstants.binauralBeat.tr,
            value: beatFrequency,
            selected: selectedTarget == NeomNumericTarget.binauralBeat,
            onSelect: controller.selectBinauralBeat,
            onSubmit: (text) {
              final value = double.tryParse(text.replaceAll(',', '.'));
              if (value != null && value.isFinite) {
                controller.setBinauralBeat(
                  beat: value.clamp(0, NeomGeneratorConstants.binauralBeatMax),
                );
              }
            },
            onIncrease: () {
              controller.selectBinauralBeat();
              controller.increaseSelected();
            },
            onDecrease: () {
              controller.selectBinauralBeat();
              controller.decreaseSelected();
            },
            onStepIncrease: (step) {
              controller.selectBinauralBeat();
              controller.increaseSelected(step: step);
            },
            onStepDecrease: (step) {
              controller.selectBinauralBeat();
              controller.decreaseSelected(step: step);
            },
          ),
        ];
        return constraints.maxWidth < 420 ||
                MediaQuery.textScalerOf(context).scale(12) > 18
            ? Column(
                children: [
                  cards[0],
                  const SizedBox(height: 8),
                  Center(child: voiceButton),
                  const SizedBox(height: 8),
                  cards[1],
                ],
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 508),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: cards[0]),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: voiceButton,
                      ),
                      Expanded(child: cards[1]),
                    ],
                  ),
                ),
              );
      },
    );
  });

  /// Compact Oscilloscope card with TIME control & Fullscreen icon inline in header.
  Widget _buildOscilloscopeCard(
    BuildContext context, {
    required double height,
    bool compactHeader = false,
  }) {
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 8),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(40)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  GeneratorTranslationConstants.neuroHarmonicOscilloscope.tr
                      .toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9.5,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!largeText && !compactHeader) ...[
                const Icon(Icons.speed, color: Colors.white24, size: 11),
                SizedBox(
                  width: 58,
                  height: 22,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 4.5,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 9,
                      ),
                    ),
                    child: Obx(
                      () => Slider(
                        value: controller.oscTimeScale.value,
                        min: 0.15,
                        max: 2.0,
                        activeColor: AppColor.bondiBlue.withAlpha(140),
                        inactiveColor: Colors.white10,
                        onChanged: (v) => controller.oscTimeScale.value = v,
                      ),
                    ),
                  ),
                ),
                Obx(
                  () => Text(
                    '${controller.oscTimeScale.value.toStringAsFixed(1)}x',
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      color: Colors.white38,
                      fontSize: 9.5,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Tooltip(
                message: GeneratorTranslationConstants.helpOscilloscope.tr,
                child: const Icon(
                  Icons.info_outline,
                  size: 13,
                  color: Colors.white24,
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.fullscreen,
                  color: AppColor.bondiBlue,
                  size: 17,
                ),
                onPressed: () => Sint.toNamed(
                  AppRouteConstants.oscilloscopeFullscreen,
                  arguments: controller.painterEngine,
                ),
                tooltip: 'Fullscreen',
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: height,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Obx(() {
                    final playing = controller.isPlaying.value;
                    final timeScale = controller.oscTimeScale.value;
                    return SignalPaint(
                      active: playing,
                      respectReducedMotion: false,
                      builder: (repaint) => OscilloscopePainter(
                        engine: controller.painterEngine,
                        repaint: repaint,
                        signalColor: AppColor.bondiBlue,
                        gridColor: Colors.white12,
                        timeScale: timeScale,
                      ),
                    );
                  }),
                ),
                Positioned(
                  left: 6,
                  top: 6,
                  right: 6,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Obx(
                      () => OscilloscopeNoteBadge(
                        key: const ValueKey('chamber-web-osc-note'),
                        frequencyHz: controller.currentFreq.value,
                        beatHz: controller.currentBeat.value,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Combines slim Freq slider, inline Octave selector, and Beat slider in one
  /// compact row on desktop (stacks safely on narrow or 2x text).
  Widget _buildSlidersAndOctaveRow(BuildContext context) {
    final sliderTheme = SliderTheme.of(context).copyWith(
      trackHeight: 2.5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
    );

    final freqSlider = SizedBox(
      height: 28,
      child: Obx(
        () => Slider(
          value: controller.currentFreq.value.clamp(
            NeomGeneratorConstants.frequencyMin.toDouble(),
            NeomGeneratorConstants.frequencyLimit.toDouble(),
          ),
          min: NeomGeneratorConstants.frequencyMin.toDouble(),
          max: NeomGeneratorConstants.frequencyLimit.toDouble(),
          activeColor: AppColor.bondiBlue,
          inactiveColor: Colors.white12,
          onChanged: (val) => controller.setFrequency(val),
        ),
      ),
    );

    final beatSlider = SizedBox(
      height: 28,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Obx(
          () => Slider(
            value: controller.currentBeat.value.clamp(
              0.0,
              NeomGeneratorConstants.binauralBeatMax.toDouble(),
            ),
            min: 0.0,
            max: NeomGeneratorConstants.binauralBeatMax.toDouble(),
            activeColor: Colors.purpleAccent,
            inactiveColor: Colors.white12,
            onChanged: (val) => controller.setBinauralBeat(beat: val),
          ),
        ),
      ),
    );

    final octave = _buildOctaveSelector();

    return SliderTheme(
      data: sliderTheme,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 460 ||
              MediaQuery.textScalerOf(context).scale(12) > 18;
          if (stacked) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: freqSlider),
                    const SizedBox(width: 8),
                    Expanded(child: beatSlider),
                  ],
                ),
                const SizedBox(height: 4),
                octave,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 3, child: freqSlider),
              const SizedBox(width: 10),
              SizedBox(width: 214, child: octave),
              const SizedBox(width: 10),
              Expanded(flex: 3, child: beatSlider),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOctaveSelector() => Obx(
    () => ChamberOctaveControl(
      compact: true,
      octave: controller.currentOctave.value,
      effectiveFrequency: controller.effectiveFrequency,
      onChanged: controller.setOctave,
    ),
  );

  /// Compact inline NeuroState + Coherence pill placed next to session toolbar.
  Widget _buildCompactStatusPill() {
    return Obx(
      () => VisualAnimation(
        active: controller.isPlaying.value,
        respectReducedMotion: false,
        frameInterval: const Duration(seconds: 1),
        builder: (context, clock, child) => AnimatedBuilder(
          animation: clock,
          builder: (_, _) => _buildCompactStatusPillBody(),
        ),
      ),
    );
  }

  Widget _buildCompactStatusPillBody() {
    return Obx(() {
      final playing = controller.isPlaying.value;
      final state = controller.neuroState.value;
      final incCount = controller.inciensoCount;
      final coherence = controller.painterEngine.hemisphericCoherence;
      final breathCycles = controller.inciensoTracker.totalCycles;

      const stateColors = {
        NeomNeuroState.sleep: Color(0xFF6C63FF),
        NeomNeuroState.calm: Color(0xFF4FC3F7),
        NeomNeuroState.neutral: Color(0xFF00BCD4),
        NeomNeuroState.creativity: Color(0xFFAB47BC),
        NeomNeuroState.focus: Color(0xFF66BB6A),
        NeomNeuroState.integration: Color(0xFFFFB74D),
      };
      final stateColor = playing
          ? (stateColors[state] ?? AppColor.bondiBlue)
          : Colors.white38;

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: playing ? stateColor.withAlpha(18) : Colors.white.withAlpha(6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: playing
                ? stateColor.withAlpha(70)
                : Colors.white.withAlpha(14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: playing ? stateColor : Colors.white24,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              playing ? state.nameKey.tr.toUpperCase() : '—',
              style: TextStyle(
                color: playing ? stateColor : Colors.white38,
                fontFamily: 'Courier',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            if (playing && breathCycles > 0) ...[
              const SizedBox(width: 8),
              Icon(Icons.air, size: 11, color: stateColor.withAlpha(160)),
              const SizedBox(width: 2),
              Text(
                '$breathCycles',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: stateColor.withAlpha(190),
                ),
              ),
            ],
            if (playing && incCount > 0) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.local_fire_department,
                size: 11,
                color: const Color(0xFFFF6D00).withAlpha(180),
              ),
              const SizedBox(width: 2),
              Text(
                '$incCount',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: const Color(0xFFFF6D00).withAlpha(180),
                ),
              ),
            ],
            if (playing) ...[
              const SizedBox(width: 8),
              Text(
                '${(coherence * 100).toInt()}%',
                style: TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 10,
                  color: stateColor.withAlpha(180),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  /// Compact circular icon-only voice detection button placed between Root Frequency and Beat.
  Widget _buildVoiceAndChamberRow() => Obx(
    () => ChamberVoiceMicButton(
      key: const ValueKey('chamber-web-voice'),
      recording: controller.isRecording.value,
      onPressed: () => controller.isRecording.value
          ? controller.stopRecording(applyDetectedFrequency: false)
          : controller.startRecording(),
    ),
  );

  Widget _buildLissajous(BuildContext context) {
    return SizedBox(
      height: 96,
      width: double.infinity,
      child: Obx(
        () => SignalPaint(
          active: controller.isPlaying.value,
          respectReducedMotion: false,
          builder: (repaint) => LissajousPainter(
            engine: controller.painterEngine,
            repaint: repaint,
            color: AppColor.bondiBlue,
          ),
        ),
      ),
    );
  }
}

/// Softly dims side studio columns when audio playback starts (like house lights
/// dimming in a meditation cinema) and smoothly brightens them back on hover.
class _TheaterCurtain extends StatefulWidget {
  final bool dimmed;
  final Widget child;

  const _TheaterCurtain({required this.dimmed, required this.child});

  @override
  State<_TheaterCurtain> createState() => _TheaterCurtainState();
}

class _TheaterCurtainState extends State<_TheaterCurtain> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final targetOpacity = (!widget.dimmed || _hovered) ? 1.0 : 0.64;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        opacity: targetOpacity,
        child: widget.child,
      ),
    );
  }
}

/// Minimalist 2-tab Left Column control deck combining Audio
/// (Modulación + Espacialidad) and Practice (Respiración + Neuroarmonía/Inciensos)
/// so the Right Column stays dedicated to inline Living Experiences.
class _ChamberControlDeck extends StatefulWidget {
  @override
  State<_ChamberControlDeck> createState() => _ChamberControlDeckState();
}

class _ChamberControlDeckState extends State<_ChamberControlDeck> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    final helpTooltip = _selectedTab == 0
        ? '${GeneratorTranslationConstants.helpModulation.tr}\n\n${GeneratorTranslationConstants.helpSpatiality.tr}'
        : '${GeneratorTranslationConstants.helpBreathing.tr}\n\n${GeneratorTranslationConstants.helpNeuroState.tr}';

    return Container(
      key: const ValueKey('chamber-web-control-deck'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _tabPill(
                          key: const ValueKey('chamber-deck-tab-sound'),
                          index: 0,
                          label: isEs ? 'Sonido' : 'Sound',
                          icon: Icons.graphic_eq_rounded,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: _tabPill(
                          key: const ValueKey('chamber-deck-tab-practice'),
                          index: 1,
                          label: isEs ? 'Práctica' : 'Practice',
                          icon: Icons.self_improvement_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Tooltip(
                message: helpTooltip,
                preferBelow: true,
                showDuration: const Duration(seconds: 8),
                child: const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.info_outline,
                    size: 13,
                    color: Colors.white24,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: _selectedTab == 0
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeomModulationControlPanel(),
                        SizedBox(height: 8),
                        NeomSpatialControlPanel(),
                      ],
                    )
                  : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NeomBreathControlPanel(),
                        SizedBox(height: 8),
                        NeomNeuroStateControlPanel(),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          ChamberCatalogLauncherDock(
            controller: Sint.find<NeomGeneratorController>(),
            compact: true,
          ),
        ],
      ),
    );
  }

  Widget _tabPill({
    required Key key,
    required int index,
    required String label,
    required IconData icon,
  }) {
    final active = _selectedTab == index;
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? AppColor.bondiBlue.withValues(alpha: 0.25)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? AppColor.bondiBlue.withValues(alpha: 0.65)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 13,
              color: active ? Colors.white : Colors.white54,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white54,
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
