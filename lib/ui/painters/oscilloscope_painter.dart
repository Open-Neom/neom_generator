import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../engine/neom_frequency_painter_engine.dart';
import '../../utils/musical_note_helper.dart';

class OscilloscopePainter extends CustomPainter {
  final NeomFrequencyPainterEngine engine;
  final Color signalColor;
  final Color gridColor;

  /// Time scale: 1.0 = full buffer, 0.25 = zoomed in 4x, 2.0 = zoomed out.
  final double timeScale;

  /// Locks the left edge to a rising zero-crossing so periodic tones hold steady.
  final bool triggerLock;

  OscilloscopePainter({
    required this.engine,
    required this.signalColor,
    required this.gridColor,
    this.timeScale = 1.0,
    this.triggerLock = true,
    Listenable? repaint,
  }) : super(repaint: repaint ?? engine);

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);
    _drawGrid(canvas, size);
    _drawCenterLine(canvas, size);
    _drawWave(canvas, size);
  }

  void _drawBackground(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.black, const Color(0xFF12001A)],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, paint);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final major = Paint()
      ..color = gridColor.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    final minor = Paint()
      ..color = gridColor.withValues(alpha: 0.08)
      ..strokeWidth = 0.5;

    const divisions = 10;

    for (int i = 0; i <= divisions; i++) {
      final x = size.width * i / divisions;
      final y = size.height * i / divisions;

      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? major : minor,
      );
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 5 == 0 ? major : minor,
      );
    }
  }

  void _drawCenterLine(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = signalColor.withValues(alpha: 0.22)
      ..strokeWidth = 0.8;
    final midY = size.height / 2;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), paint);
  }

  void _drawWave(Canvas canvas, Size size) {
    final ordered = engine.copyOrderedSamples();
    if (ordered.isEmpty) return;

    // Apply time scale: show only a portion of the buffer when zoomed in
    final visibleCount = (ordered.length * timeScale.clamp(0.1, 2.0))
        .round()
        .clamp(10, ordered.length);
    final startIdx = triggerLock
        ? MusicalNoteHelper.findRisingZeroCrossing(ordered, visibleCount)
        : ordered.length - visibleCount;

    final path = Path();
    final midY = size.height / 2;
    final scaleY = size.height * 0.4;

    // On web, downsample to reduce path complexity
    final step = kIsWeb ? 2 : 1;
    final denom = (visibleCount - 1).clamp(1, ordered.length);
    var first = true;
    for (int i = 0; i < visibleCount; i += step) {
      final x = size.width * i / denom;
      final y = midY - ordered[startIdx + i] * scaleY;

      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }

    // Glow — skip blur on web (expensive canvas operation)
    if (!kIsWeb) {
      final glow = Paint()
        ..color = signalColor.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawPath(path, glow);
    }

    // Signal — slightly thicker on web to compensate for missing glow
    final signal = Paint()
      ..color = signalColor.withValues(alpha: kIsWeb ? 0.9 : 1.0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = kIsWeb ? 2.2 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, signal);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
