import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../utils/musical_note_helper.dart';

class NeomOscilloscopeFullscreenPainter extends CustomPainter {
  final List<double> samples;

  /// Optional stereo buffers used when [dualChannel] is true.
  final List<double>? leftSamples;
  final List<double>? rightSamples;

  /// Circular buffer write pointer (`>= 0`) when [samples] is a live ring
  /// buffer, or `-1` when [samples] is already chronologically ordered.
  final int writeIndex;

  /// Changes whenever a sample is written.
  ///
  /// [samples] is a reused buffer, so its identity never changes and comparing
  /// it in [shouldRepaint] always reported "unchanged" — the live scope only
  /// redrew when a control moved.
  final int sampleRevision;
  final Color signalColor;
  final Color rightSignalColor;
  final Color gridColor;
  final double thickness;
  final double waveScale;
  final double timeScale;
  final bool showGrid;
  final bool showGlow;
  final bool isPaused;
  final bool triggerLock;
  final bool dualChannel;
  final int sampleRate;

  NeomOscilloscopeFullscreenPainter({
    required this.samples,
    required this.sampleRevision,
    required this.signalColor,
    required this.gridColor,
    this.leftSamples,
    this.rightSamples,
    this.writeIndex = -1,
    this.rightSignalColor = const Color(0xFFC084FC),
    this.thickness = 1.8,
    this.waveScale = 0.4,
    this.timeScale = 1.0,
    this.showGrid = true,
    this.showGlow = true,
    this.isPaused = false,
    this.triggerLock = true,
    this.dualChannel = false,
    this.sampleRate = 44100,
    super.repaint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);

    final visibleSamples = samples.isEmpty
        ? 0
        : (samples.length / timeScale).round().clamp(10, samples.length);

    if (showGrid) {
      _drawGrid(canvas, size, visibleSamples);
    }

    _drawCenterLine(canvas, size);
    _drawWaves(canvas, size, visibleSamples);

    if (isPaused) {
      _drawPauseOverlay(canvas, size);
    }

    _drawBorder(canvas, size);
  }

  void _drawBackground(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF050510),
          Color(0xFF0A0015),
          Color(0xFF050510),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, paint);
  }

  void _drawGrid(Canvas canvas, Size size, int visibleSamples) {
    final major = Paint()
      ..color = gridColor.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    final minor = Paint()
      ..color = gridColor.withValues(alpha: 0.08)
      ..strokeWidth = 0.5;

    const divisionsH = 20;
    const divisionsV = 10;

    // Líneas verticales
    for (int i = 0; i <= divisionsH; i++) {
      final x = size.width * i / divisionsH;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? major : minor,
      );
    }

    // Líneas horizontales
    for (int i = 0; i <= divisionsV; i++) {
      final y = size.height * i / divisionsV;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 5 == 0 ? major : minor,
      );
    }

    // Subtle amplitude & timebase graticule markings
    final midY = size.height / 2;
    final scaleY = size.height * waveScale;
    const labelStyle = TextStyle(
      color: Color(0x55FFFFFF),
      fontFamily: 'Courier',
      fontSize: 9,
    );

    _drawText(canvas, '+1.0', Offset(6, (midY - scaleY - 6).clamp(52.0, size.height - 20)), labelStyle);
    _drawText(canvas, '0.0', Offset(6, midY - 12), labelStyle);
    _drawText(canvas, '-1.0', Offset(6, (midY + scaleY - 6).clamp(52.0, size.height - 20)), labelStyle);

    if (visibleSamples > 0) {
      final msDiv = MusicalNoteHelper.msPerDivision(
        visibleSamples: visibleSamples,
        sampleRate: sampleRate,
        majorDivisions: 4, // 20 minor divisions / 5 = 4 major divisions
      );
      if (msDiv > 0) {
        _drawText(
          canvas,
          '${msDiv.toStringAsFixed(2)} ms/div',
          Offset(size.width * 0.5 - 38, size.height - 20),
          labelStyle,
        );
      }
    }
  }

  void _drawCenterLine(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = signalColor.withValues(alpha: 0.3)
      ..strokeWidth = 1;

    final midY = size.height / 2;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), paint);

    if (triggerLock) {
      // Tiny rising-edge trigger marker on the left edge
      final marker = Path()
        ..moveTo(2, midY - 5)
        ..lineTo(9, midY)
        ..lineTo(2, midY + 5)
        ..close();
      canvas.drawPath(
        marker,
        Paint()..color = signalColor.withValues(alpha: 0.85),
      );
    }
  }

  void _drawWaves(Canvas canvas, Size size, int visibleSamples) {
    if (samples.isEmpty || visibleSamples < 2) return;

    final hasDual = dualChannel &&
        leftSamples != null &&
        rightSamples != null &&
        leftSamples!.length == samples.length &&
        rightSamples!.length == samples.length;

    if (hasDual) {
      final orderedLeft =
          MusicalNoteHelper.unwrapCircularBuffer(leftSamples!, writeIndex);
      final orderedRight =
          MusicalNoteHelper.unwrapCircularBuffer(rightSamples!, writeIndex);

      // Lock trigger on Left channel so Right visibly drifts at the binaural beat rate.
      final startIndex = triggerLock
          ? MusicalNoteHelper.findRisingZeroCrossing(orderedLeft, visibleSamples)
          : orderedLeft.length - visibleSamples;

      _paintTrace(
        canvas,
        size,
        orderedRight,
        startIndex,
        visibleSamples,
        rightSignalColor,
      );
      _paintTrace(
        canvas,
        size,
        orderedLeft,
        startIndex,
        visibleSamples,
        signalColor,
      );
      return;
    }

    final ordered = MusicalNoteHelper.unwrapCircularBuffer(samples, writeIndex);
    final startIndex = triggerLock
        ? MusicalNoteHelper.findRisingZeroCrossing(ordered, visibleSamples)
        : ordered.length - visibleSamples;

    // Subtle peak guide lines when a live signal is present
    var peak = 0.0;
    for (int i = 0; i < visibleSamples; i++) {
      final absV = ordered[startIndex + i].abs();
      if (absV > peak) peak = absV;
    }
    if (peak > 0.04) {
      final midY = size.height / 2;
      final scaleY = size.height * waveScale;
      final peakPaint = Paint()
        ..color = signalColor.withValues(alpha: 0.16)
        ..strokeWidth = 0.8;
      final topY = midY - peak * scaleY;
      final botY = midY + peak * scaleY;
      _drawDashedHorizontal(canvas, topY, size.width, peakPaint);
      _drawDashedHorizontal(canvas, botY, size.width, peakPaint);
    }

    _paintTrace(
      canvas,
      size,
      ordered,
      startIndex,
      visibleSamples,
      signalColor,
    );
  }

  void _paintTrace(
    Canvas canvas,
    Size size,
    List<double> ordered,
    int startIndex,
    int visibleSamples,
    Color color,
  ) {
    final path = Path();
    final midY = size.height / 2;
    final scaleY = size.height * waveScale;
    final denom = math.max(1, visibleSamples - 1);

    for (int i = 0; i < visibleSamples; i++) {
      final sampleIndex = (startIndex + i).clamp(0, ordered.length - 1);
      final x = size.width * i / denom;
      final y = midY - ordered[sampleIndex] * scaleY;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Glow effect (lighter on Web to keep 60fps smooth)
    if (showGlow) {
      if (!kIsWeb) {
        final glow = Paint()
          ..color = color.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness * 4
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
        canvas.drawPath(path, glow);
      }

      final glowInner = Paint()
        ..color = color.withValues(alpha: kIsWeb ? 0.18 : 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * (kIsWeb ? 2.6 : 2.0);
      if (!kIsWeb) {
        glowInner.maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      }
      canvas.drawPath(path, glowInner);
    }

    // Señal principal
    final signal = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, signal);
  }

  void _drawDashedHorizontal(
    Canvas canvas,
    double y,
    double width,
    Paint paint,
  ) {
    const dash = 6.0;
    const gap = 8.0;
    double x = 0;
    while (x < width) {
      final end = math.min(x + dash, width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += dash + gap;
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  void _drawPauseOverlay(Canvas canvas, Size size) {
    final overlay = Paint()..color = Colors.black.withValues(alpha: 0.16);
    canvas.drawRect(Offset.zero & size, overlay);

    final markerPaint = Paint()
      ..color = signalColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.5;

    final centerX = size.width / 2;
    canvas.drawLine(
      Offset(centerX, 0),
      Offset(centerX, size.height),
      markerPaint,
    );
  }

  void _drawBorder(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = signalColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(4),
    );

    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant NeomOscilloscopeFullscreenPainter oldDelegate) {
    return sampleRevision != oldDelegate.sampleRevision ||
        writeIndex != oldDelegate.writeIndex ||
        samples != oldDelegate.samples ||
        leftSamples != oldDelegate.leftSamples ||
        rightSamples != oldDelegate.rightSamples ||
        signalColor != oldDelegate.signalColor ||
        rightSignalColor != oldDelegate.rightSignalColor ||
        thickness != oldDelegate.thickness ||
        waveScale != oldDelegate.waveScale ||
        timeScale != oldDelegate.timeScale ||
        showGrid != oldDelegate.showGrid ||
        showGlow != oldDelegate.showGlow ||
        isPaused != oldDelegate.isPaused ||
        triggerLock != oldDelegate.triggerLock ||
        dualChannel != oldDelegate.dualChannel ||
        sampleRate != oldDelegate.sampleRate;
  }
}
