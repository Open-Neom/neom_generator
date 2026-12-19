import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/utils/constants/app_page_id_constants.dart';
import 'package:sint/sint.dart';

import '../widgets/chamber_controls.dart';
import '../widgets/visual_animation.dart';
import 'neom_oscilloscope_controller.dart';
import 'neom_oscilloscope_fullscreen_painter.dart';

class NeomOscilloscopeFullscreenPage extends StatelessWidget {
  const NeomOscilloscopeFullscreenPage({super.key});

  static const Color _rightChannelColor = Color(0xFFC084FC);
  static const Color _inTuneColor = Color(0xFF34D399);
  static const Color _offTuneColor = Color(0xFFFBBF24);

  @override
  Widget build(BuildContext context) {
    return SintBuilder<NeomOscilloscopeController>(
      id: AppPageIdConstants.oscilloscope,
      init: NeomOscilloscopeController(),
      builder: (controller) => Scaffold(
        backgroundColor: AppColor.darkBackground,
        body: Listener(
          onPointerSignal: (signal) {
            if (signal is PointerScrollEvent) {
              final delta = signal.scrollDelta.dy > 0 ? -0.15 : 0.15;
              controller.setTimeScale(controller.timeScale.value + delta);
            }
          },
          child: GestureDetector(
            onTap: controller.togglePause,
            onLongPressStart: (_) => controller.onLongPressStart(),
            onLongPressEnd: (_) => controller.onLongPressEnd(),
            onScaleUpdate: (details) {
              if (details.scale != 1.0) {
                final delta = (details.scale - 1.0) * 0.01;
                controller.setWaveScale(controller.waveScale.value + delta);
              }
            },
            child: Stack(
              children: [
                // Refresh only the canvas; controls rebuild on controller updates.
                Positioned.fill(
                  child: RepaintBoundary(
                    child: VisualAnimation(
                      active: !controller.isPaused.value,
                      respectReducedMotion: false,
                      builder: (context, clock, child) => CustomPaint(
                        painter: NeomOscilloscopeFullscreenPainter(
                          samples: controller.displaySamples,
                          leftSamples: controller.displayLeftSamples,
                          rightSamples: controller.displayRightSamples,
                          writeIndex: controller.displayWriteIndex,
                          sampleRevision: controller.displayRevision,
                          signalColor: controller.isPaused.value
                              ? AppColor.bondiBlue.withValues(alpha: 0.6)
                              : AppColor.bondiBlue,
                          rightSignalColor: controller.isPaused.value
                              ? _rightChannelColor.withValues(alpha: 0.55)
                              : _rightChannelColor,
                          gridColor: Colors.white12,
                          thickness: controller.waveThickness.value,
                          waveScale: controller.waveScale.value,
                          timeScale: controller.timeScale.value,
                          showGrid: controller.showGrid.value,
                          showGlow: controller.showGlow.value,
                          isPaused: controller.isPaused.value,
                          triggerLock: controller.triggerLock.value,
                          dualChannel: controller.dualChannel.value,
                          repaint: clock,
                        ),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),

                // HUD superior: nota musical más cercana, afinación en cents y telemetría acústica
                Positioned(
                  top: 10,
                  left: 64,
                  right: 74,
                  child: Center(
                    child: VisualAnimation(
                      active: !controller.isPaused.value,
                      respectReducedMotion: false,
                      builder: (context, clock, child) =>
                          _buildAcousticNoteHud(controller),
                    ),
                  ),
                ),

                // Panel de controles numéricos (derecha)
                Positioned(
                  right: 10,
                  top: 8,
                  bottom: 56,
                  child: Center(
                    child: SingleChildScrollView(
                      child: _buildControlPanel(controller),
                    ),
                  ),
                ),

                // Botón de salir (esquina superior izquierda)
                Positioned(
                  top: 10,
                  left: 10,
                  child: _buildExitButton(controller),
                ),

                // Barra inferior: gestos (izquierda) + modos de osciloscopio (derecha)
                Positioned(
                  bottom: 10,
                  left: 10,
                  right: 10,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: _buildInfoPanel(controller),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildModeToggleBar(controller),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAcousticNoteHud(NeomOscilloscopeController controller) {
    final note = controller.nearestNote;
    final rightNote = controller.nearestRightNote;
    final leftHz = controller.activeLeftHz;
    final rightHz = controller.activeRightHz;
    final beatHz = controller.activeBeatHz;
    final subHz = controller.activeSubHz;
    final band = controller.eegBandName;
    final metrics = controller.currentMetrics;
    final a4Ref = controller.a4ReferenceHz.value.round();

    final accentColor = note == null
        ? Colors.white54
        : (note.isInTune ? _inTuneColor : _offTuneColor);

    return GestureDetector(
      // Swallow taps inside the HUD so clicking A4=440/432 doesn't pause the scope.
      onTap: () {},
      child: Container(
        key: const ValueKey('osc-musical-note-hud'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: controller.isPaused.value
                ? AppColor.bondiBlue.withValues(alpha: 0.6)
                : Colors.white12,
          ),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.center,
          children: [
            // Bloque Nota Musical + Cents
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.music_note, color: accentColor, size: 16),
                const SizedBox(width: 4),
                Text(
                  note?.label ?? '--',
                  key: const ValueKey('osc-nearest-note'),
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Courier',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    note.solfegeLabel,
                    key: const ValueKey('osc-solfege-note'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _CentsTuningBar(
                    cents: note.cents,
                    color: accentColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    note.formattedCents,
                    key: const ValueKey('osc-cents-readout'),
                    style: TextStyle(
                      color: accentColor,
                      fontFamily: 'Courier',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),

            // Botón conmutador A4 = 440 / 432 Hz
            GestureDetector(
              key: const ValueKey('osc-a4-ref-toggle'),
              onTap: controller.toggleA4Reference,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColor.bondiBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: AppColor.bondiBlue.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  'A4=$a4Ref',
                  style: const TextStyle(
                    color: AppColor.bondiBlue,
                    fontFamily: 'Courier',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Frecuencias L / R / Beat / Banda
            if (leftHz > 0)
              _buildMetricChip(
                beatHz >= 0.05
                    ? 'L ${leftHz.toStringAsFixed(1)} · R ${rightHz.toStringAsFixed(1)} Hz'
                    : '${leftHz.toStringAsFixed(1)} Hz',
                color: AppColor.bondiBlue,
              ),

            if (beatHz >= 0.05)
              _buildMetricChip(
                band.isNotEmpty
                    ? 'Δ ${beatHz.toStringAsFixed(1)} Hz · $band'
                    : 'Δ ${beatHz.toStringAsFixed(1)} Hz',
                color: _rightChannelColor,
              ),

            if (rightNote != null && rightNote.label != note?.label)
              _buildMetricChip(
                'R: ${rightNote.label} ${rightNote.formattedCents}',
                color: _rightChannelColor,
              ),

            if (subHz > 0)
              _buildMetricChip(
                'SUB ${subHz.toStringAsFixed(0)} Hz',
                color: Colors.tealAccent,
              ),

            if (note != null)
              _buildMetricChip(
                'T ${note.periodMs.toStringAsFixed(2)} ms · λ ${note.wavelengthCm.toStringAsFixed(0)} cm',
                color: Colors.white60,
              ),

            _buildMetricChip(
              metrics.hasSignal
                  ? '${metrics.dbfs.toStringAsFixed(1)} dBFS'
                  : (controller.isAudioPlaying ? 'LIVE' : 'STANDBY'),
              color: metrics.hasSignal ? Colors.white70 : Colors.white38,
            ),

            if (controller.dualChannel.value)
              _buildMetricChip('L cyan · R violet', color: _rightChannelColor),

            if (controller.isPaused.value)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColor.bondiBlue.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColor.bondiBlue),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.pause, color: Colors.white, size: 11),
                    SizedBox(width: 4),
                    Text(
                      'PAUSED',
                      style: TextStyle(
                        color: AppColor.bondiBlue,
                        fontFamily: 'Courier',
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricChip(String text, {required Color color}) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontFamily: 'Courier',
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildControlPanel(NeomOscilloscopeController controller) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Grosor de onda
        _buildControlGroup(
          icon: Icons.line_weight,
          label: 'THICK',
          value: controller.waveThickness.value.toStringAsFixed(1),
          onIncrease: controller.increaseThickness,
          onDecrease: controller.decreaseThickness,
        ),
        const SizedBox(height: 8),

        // Escala vertical (altura)
        _buildControlGroup(
          icon: Icons.height,
          label: 'HEIGHT',
          value: '${(controller.waveScale.value * 100).toInt()}%',
          onIncrease: controller.increaseScale,
          onDecrease: controller.decreaseScale,
        ),
        const SizedBox(height: 8),

        // Escala temporal (compresión)
        _buildControlGroup(
          icon: Icons.speed,
          label: 'TIME',
          value: '${controller.timeScale.value.toStringAsFixed(2)}x',
          onIncrease: controller.increaseTimeScale,
          onDecrease: controller.decreaseTimeScale,
        ),
      ],
    );
  }

  Widget _buildModeToggleBar(NeomOscilloscopeController controller) {
    return GestureDetector(
      // Prevent taps on the toggle bar background from pausing the trace.
      onTap: () {},
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCompactModeChip(
            key: const ValueKey('osc-trigger-toggle'),
            label: 'TRIG',
            icon: Icons.bolt,
            isActive: controller.triggerLock.value,
            onTap: controller.toggleTriggerLock,
            tooltip: 'Rising zero-crossing trigger lock',
          ),
          const SizedBox(width: 6),
          _buildCompactModeChip(
            key: const ValueKey('osc-dual-toggle'),
            label: controller.dualChannel.value ? 'L/R' : 'MIX',
            icon: Icons.graphic_eq,
            isActive: controller.dualChannel.value,
            activeColor: _rightChannelColor,
            onTap: controller.toggleDualChannel,
            tooltip: 'Toggle MIX / Dual Stereo L-R',
          ),
          const SizedBox(width: 6),
          _buildToggleButton(
            icon: Icons.grid_on,
            isActive: controller.showGrid.value,
            onTap: controller.toggleGrid,
            tooltip: 'Grid',
          ),
          const SizedBox(width: 6),
          _buildToggleButton(
            icon: Icons.blur_on,
            isActive: controller.showGlow.value,
            onTap: controller.toggleGlow,
            tooltip: 'Glow',
          ),
        ],
      ),
    );
  }

  Widget _buildCompactModeChip({
    Key? key,
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    required String tooltip,
    Color activeColor = AppColor.bondiBlue,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        key: key,
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: isActive
                ? activeColor.withValues(alpha: 0.28)
                : Colors.black54,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? activeColor : Colors.white12,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive ? activeColor : Colors.white38,
                size: 15,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : Colors.white38,
                  fontFamily: 'Courier',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControlGroup({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onIncrease,
    required VoidCallback onDecrease,
  }) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white54, size: 14),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 8,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 5),
          AcceleratingHoldArea(
            onStep: onIncrease,
            child: Container(
              width: 36,
              height: 24,
              decoration: BoxDecoration(
                color: AppColor.bondiBlue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.add, color: Colors.white70, size: 16),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Courier',
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          AcceleratingHoldArea(
            onStep: onDecrease,
            child: Container(
              width: 36,
              height: 24,
              decoration: BoxDecoration(
                color: AppColor.bondiBlue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(Icons.remove, color: Colors.white70, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 36,
          decoration: BoxDecoration(
            color: isActive
                ? AppColor.bondiBlue.withValues(alpha: 0.3)
                : Colors.black54,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? AppColor.bondiBlue : Colors.white12,
            ),
          ),
          child: Icon(
            icon,
            color: isActive ? AppColor.bondiBlue : Colors.white38,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildExitButton(NeomOscilloscopeController controller) {
    return GestureDetector(
      onTap: controller.exitFullscreen,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: const Icon(
          Icons.fullscreen_exit,
          color: Colors.white70,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildInfoPanel(NeomOscilloscopeController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          _buildInfoItem('TAP', 'pause'),
          _buildInfoItem('HOLD', 'freeze'),
          _buildInfoItem('PINCH / WHEEL', 'zoom'),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String key, String action) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColor.bondiBlue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            key,
            style: const TextStyle(
              color: AppColor.bondiBlue,
              fontFamily: 'Courier',
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          action,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 9.5,
          ),
        ),
      ],
    );
  }
}

/// Compact [-50¢ .. 0¢ .. +50¢] visual tuning bar for the nearest musical note.
class _CentsTuningBar extends StatelessWidget {
  final double cents;
  final Color color;

  const _CentsTuningBar({
    required this.cents,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = ((cents.clamp(-50.0, 50.0) + 50.0) / 100.0);
    const barWidth = 54.0;
    const dotSize = 7.0;

    return SizedBox(
      width: barWidth,
      height: 12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Track
          Container(
            height: 2.5,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Center 0¢ tick
          Container(
            width: 1.5,
            height: 10,
            color: Colors.white38,
          ),
          // Tuning indicator dot
          Positioned(
            left: (normalized * (barWidth - dotSize)).clamp(0.0, barWidth - dotSize),
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
