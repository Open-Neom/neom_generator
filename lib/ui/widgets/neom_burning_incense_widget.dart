import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:sint/sint.dart';

import '../neom_generator_controller.dart';
import 'chamber_center_portal.dart';
import 'visual_animation.dart';

/// Living 60 FPS **Burning Incense Stick** progress visualization for Cámara Neom
/// and Modo Inmersión.
///
/// Mirrors the real-time consumption (`0% -> 100%`) of an active `Incienso` or
/// timed practice session (`freeSessionMinutes > 0`) with a dark sandalwood
/// shaft, fallen silver-gray ash bed, pulsing amber-orange coal ember, and
/// drifting ethereal smoke curls tinted by the session aura.
///
/// Supports both:
/// - [Axis.horizontal]: slim studio bar with Incienso title + countdown timer
/// - [Axis.vertical]: poetic vertical stick quietly burning down the edge of
///   Modo Inmersión so practitioners sense session progress without a clock.
class NeomBurningIncenseWidget extends StatelessWidget {
  final NeomGeneratorController controller;
  final Axis axis;
  final bool showWhenFreePlaying;

  const NeomBurningIncenseWidget({
    super.key,
    required this.controller,
    this.axis = Axis.horizontal,
    this.showWhenFreePlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    return Obx(() {
      // Subscribe to core playback/timing observables cleanly (safe for fakes).
      final isPlaying = controller.isPlaying.value;
      // Keep progress reactive while audio plays via wavePhase tick and on
      // Incienso load/clear transitions.
      try {
        controller.wavePhase.value;
      } catch (_) {}
      try {
        controller.activeInciensoRevision.value;
      } catch (_) {}
      int freeMins = 0;
      try {
        freeMins = controller.freeSessionMinutes.value;
      } catch (_) {}

      Duration? total;
      Duration elapsed = Duration.zero;
      Duration? remaining;
      String label = '';
      double progress = 0.0;
      try {
        total = controller.incenseTotalDuration;
        elapsed = controller.sessionElapsed;
        remaining = controller.sessionRemaining;
        label = controller.activeIncenseLabel;
        progress = controller.incenseProgress;
      } catch (_) {}

      final hasTimed = total != null && total > Duration.zero;
      if (!hasTimed && !(showWhenFreePlaying && isPlaying)) {
        return const SizedBox.shrink();
      }

      // Free untimed session uses a calm 10-minute repeating visual burn cycle.
      final effectiveProgress = hasTimed
          ? progress.clamp(0.0, 1.0)
          : ((elapsed.inMilliseconds % 600000) / 600000.0).clamp(0.0, 1.0);

      Color auraColor = const Color(0xFF64FFDA);
      try {
        final preset = readCenterPortalPreset(controller);
        final custom = readUseCustomCenterSymbol(controller);
        final mode = readCenterVisualMode(controller);
        if (custom) {
          auraColor = Color(preset.glowColorValue);
        } else if (mode != null) {
          auraColor = mode.accentColor;
        }
      } catch (_) {}

      final effectiveLabel = label.isNotEmpty
          ? label
          : freeMins > 0
          ? (isEs ? 'Incienso · $freeMins min' : 'Incense · $freeMins min')
          : (isEs ? 'Incienso vivo' : 'Living incense');

      final timeText = hasTimed
          ? _formatMmSs(remaining ?? Duration.zero)
          : _formatMmSs(elapsed);

      if (axis == Axis.vertical) {
        return _VerticalBurningIncense(
          progress: effectiveProgress,
          isBurning: isPlaying,
          auraColor: auraColor,
          timeText: timeText,
          label: effectiveLabel,
        );
      }

      return _HorizontalBurningIncense(
        progress: effectiveProgress,
        isBurning: isPlaying,
        auraColor: auraColor,
        timeText: timeText,
        label: effectiveLabel,
        hasTimed: hasTimed,
      );
    });
  }

  static String _formatMmSs(Duration d) {
    final total = max(0, d.inSeconds);
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

class _HorizontalBurningIncense extends StatelessWidget {
  final double progress;
  final bool isBurning;
  final Color auraColor;
  final String timeText;
  final String label;
  final bool hasTimed;

  const _HorizontalBurningIncense({
    required this.progress,
    required this.isBurning,
    required this.auraColor,
    required this.timeText,
    required this.label,
    required this.hasTimed,
  });

  @override
  Widget build(BuildContext context) {
    final emberColor = isBurning
        ? const Color(0xFFFF8A3D)
        : Colors.white38;
    return Container(
      key: const ValueKey('chamber-burning-incense-bar'),
      height: 30,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (isBurning ? emberColor : auraColor).withValues(alpha: 0.32),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 13.5,
            color: emberColor,
          ),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: VisualAnimation(
              active: isBurning,
              respectReducedMotion: false,
              duration: const Duration(seconds: 9),
              builder: (_, clock, _) => AnimatedBuilder(
                animation: clock,
                builder: (_, _) => CustomPaint(
                  painter: NeomBurningIncensePainter(
                    progress: progress,
                    isBurning: isBurning,
                    smokePhase: clock.value * 2 * pi,
                    auraColor: auraColor,
                    axis: Axis.horizontal,
                  ),
                  size: const Size(double.infinity, 28),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            hasTimed ? '-$timeText' : timeText,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isBurning ? const Color(0xFFFFB74D) : Colors.white54,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalBurningIncense extends StatelessWidget {
  final double progress;
  final bool isBurning;
  final Color auraColor;
  final String timeText;
  final String label;

  const _VerticalBurningIncense({
    required this.progress,
    required this.isBurning,
    required this.auraColor,
    required this.timeText,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$label · $timeText',
      child: Container(
        key: const ValueKey('chamber-burning-incense-vertical'),
        width: 44,
        height: 196,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.24),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: (isBurning ? const Color(0xFFFF8A3D) : auraColor)
                .withValues(alpha: 0.24),
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: VisualAnimation(
                active: isBurning,
                respectReducedMotion: false,
                duration: const Duration(seconds: 10),
                builder: (_, clock, _) => AnimatedBuilder(
                  animation: clock,
                  builder: (_, _) => CustomPaint(
                    painter: NeomBurningIncensePainter(
                      progress: progress,
                      isBurning: isBurning,
                      smokePhase: clock.value * 2 * pi,
                      auraColor: auraColor,
                      axis: Axis.vertical,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              timeText,
              style: TextStyle(
                fontFamily: 'Courier',
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
                color: isBurning
                    ? const Color(0xFFFFCC80).withValues(alpha: 0.85)
                    : Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CustomPainter rendering the sandalwood incense stick, bamboo base, fallen
/// ash trail, pulsing ember coal, and translucent aura-tinted rising smoke wisps.
class NeomBurningIncensePainter extends CustomPainter {
  final double progress;
  final bool isBurning;
  final double smokePhase;
  final Color auraColor;
  final Axis axis;

  const NeomBurningIncensePainter({
    required this.progress,
    required this.isBurning,
    required this.smokePhase,
    required this.auraColor,
    this.axis = Axis.horizontal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    if (axis == Axis.vertical) {
      _paintVertical(canvas, size);
    } else {
      _paintHorizontal(canvas, size);
    }
  }

  void _paintHorizontal(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final y = size.height * 0.68;
    const holderLen = 14.0;
    final startX = 4.0 + holderLen;
    final endX = max(startX + 10.0, size.width - 8.0);
    final burnLen = endX - startX;
    // Burns from right (tip) toward left (bamboo holder).
    final emberX = endX - burnLen * p;

    // 1. Bamboo holder stem on the left.
    canvas.drawLine(
      Offset(4.0, y),
      Offset(startX, y),
      Paint()
        ..color = const Color(0xFFB68C5A)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // 2. Fallen ash trail behind the ember (right side already consumed).
    if (p > 0.005) {
      final ashPaint = Paint()
        ..color = const Color(0xFF9EA7B3).withValues(alpha: 0.28)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(emberX + 2.0, y + 0.8), Offset(endX, y + 0.8), ashPaint);

      // Subtle ash specks along the consumed bed.
      final speckPaint = Paint()
        ..color = const Color(0xFFCFD8DC).withValues(alpha: 0.34);
      final steps = max(2, ((endX - emberX) / 9.0).floor());
      for (int i = 1; i < steps; i++) {
        final sx = emberX + (endX - emberX) * (i / steps);
        final sy = y + 1.4 + sin(i * 2.7) * 1.1;
        canvas.drawCircle(Offset(sx, sy), 0.9, speckPaint);
      }
    }

    // 3. Unburned sandalwood / charcoal incense shaft.
    if (emberX > startX + 1.0) {
      final shaftPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(startX, y),
          Offset(emberX, y),
          const [Color(0xFF4A352A), Color(0xFF6E4B3A), Color(0xFF3A2820)],
          const [0.0, 0.72, 1.0],
        )
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(startX, y), Offset(emberX, y), shaftPaint);
    }

    // 4. Glowing coal ember + rising smoke curls.
    final emberCenter = Offset(emberX, y);
    if (isBurning && p < 0.999) {
      _paintSmoke(
        canvas,
        origin: Offset(emberX, y - 2.0),
        maxRise: min(size.height * 0.66, 18.0),
        spreadX: 7.5,
      );
      _paintEmber(canvas, emberCenter, radius: 3.4);
    } else {
      canvas.drawCircle(
        emberCenter,
        2.1,
        Paint()..color = const Color(0xFF9E9E9E).withValues(alpha: 0.55),
      );
    }
  }

  void _paintVertical(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final cx = size.width * 0.5;
    final topY = size.height * 0.30; // Leave generous headspace above for smoke
    final holderTopY = size.height - 18.0;
    final bottomY = size.height - 4.0;
    final burnLen = max(16.0, holderTopY - topY);
    // Burns from top tip downward toward the holder.
    final emberY = topY + burnLen * p;

    // 1. Ceramic/wooden holder base at bottom.
    canvas.drawLine(
      Offset(cx, holderTopY),
      Offset(cx, bottomY),
      Paint()
        ..color = const Color(0xFFB68C5A)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, bottomY), width: 18, height: 4.5),
      Paint()..color = const Color(0xFF6D4C41).withValues(alpha: 0.75),
    );

    // 2. Faint ash ghost trail where stick has burned.
    if (p > 0.005) {
      canvas.drawLine(
        Offset(cx, topY),
        Offset(cx, emberY - 2.0),
        Paint()
          ..color = const Color(0xFFB0BEC5).withValues(alpha: 0.16)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    // 3. Unburned vertical sandalwood stick.
    if (holderTopY > emberY + 1.0) {
      final shaftPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, emberY),
          Offset(cx, holderTopY),
          const [Color(0xFF3E2723), Color(0xFF6E4B3A), Color(0xFF4E342E)],
          const [0.0, 0.35, 1.0],
        )
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx, emberY), Offset(cx, holderTopY), shaftPaint);
    }

    // 4. Ember + graceful tall rising smoke wisps.
    final emberCenter = Offset(cx, emberY);
    if (isBurning && p < 0.999) {
      _paintSmoke(
        canvas,
        origin: Offset(cx, emberY - 3.0),
        maxRise: min(emberY - 4.0, 56.0),
        spreadX: min(size.width * 0.36, 12.0),
      );
      _paintEmber(canvas, emberCenter, radius: 3.8);
    } else {
      canvas.drawCircle(
        emberCenter,
        2.2,
        Paint()..color = const Color(0xFF9E9E9E).withValues(alpha: 0.50),
      );
    }
  }

  void _paintEmber(Canvas canvas, Offset center, {required double radius}) {
    final pulse = 0.86 + 0.14 * sin(smokePhase * 3.0);
    final haloR = radius * 3.0 * pulse;
    final haloPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        haloR,
        [
          const Color(0xFFFFE082).withValues(alpha: 0.95),
          const Color(0xFFFF6D00).withValues(alpha: 0.62),
          const Color(0xFFD84315).withValues(alpha: 0.0),
        ],
        const [0.0, 0.45, 1.0],
      );
    canvas.drawCircle(center, haloR, haloPaint);

    // Hot ember core
    canvas.drawCircle(
      center,
      radius * 0.72 * pulse,
      Paint()..color = const Color(0xFFFFAB40),
    );
    canvas.drawCircle(
      center,
      radius * 0.34,
      Paint()..color = const Color(0xFFFFF8E1),
    );
  }

  void _paintSmoke(
    Canvas canvas, {
    required Offset origin,
    required double maxRise,
    required double spreadX,
  }) {
    if (maxRise <= 3.0) return;
    final tint = Color.lerp(const Color(0xFFE0F7FA), auraColor, 0.35)!;

    for (int i = 0; i < 3; i++) {
      final phase = smokePhase + i * 2.1;
      final sway1 = sin(phase) * spreadX * (0.45 + i * 0.18);
      final sway2 = cos(phase * 1.3 + i) * spreadX * (0.70 + i * 0.15);
      final topX = origin.dx + sin(phase * 0.7 + i * 1.4) * spreadX;
      final rise = maxRise * (0.76 + 0.12 * i);

      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..cubicTo(
          origin.dx + sway1,
          origin.dy - rise * 0.36,
          origin.dx - sway2,
          origin.dy - rise * 0.72,
          topX,
          origin.dy - rise,
        );

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.6 + i * 0.55
        ..shader = ui.Gradient.linear(
          origin,
          Offset(topX, origin.dy - rise),
          [
            tint.withValues(alpha: 0.44 - i * 0.09),
            tint.withValues(alpha: 0.22 - i * 0.05),
            tint.withValues(alpha: 0.0),
          ],
          const [0.0, 0.55, 1.0],
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant NeomBurningIncensePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isBurning != isBurning ||
      oldDelegate.smokePhase != smokePhase ||
      oldDelegate.auraColor != auraColor ||
      oldDelegate.axis != axis;
}
