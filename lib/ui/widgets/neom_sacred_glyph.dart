import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Shared renderer for sacred/chakra center glyphs across chips, orbs,
/// Cámara Neom's circular dial, Modo Inmersión, and Mandala Canvas painters.
///
/// Renders the Third Eye (Ajna) token (`👁`) as a razor-sharp vector Mystic Eye
/// so it never falls back to a platform emoji font or duplicates the `ॐ` glyph.
class NeomSacredGlyph extends StatelessWidget {
  static const String thirdEyeToken = '👁';

  static bool isThirdEye(String? glyph) => glyph == thirdEyeToken;

  final String glyph;
  final double size;
  final Color color;
  final Color? glowColor;
  final List<Shadow>? shadows;

  const NeomSacredGlyph({
    super.key,
    required this.glyph,
    required this.size,
    required this.color,
    this.glowColor,
    this.shadows,
  });

  /// Draws the vector Mystic Third Eye centered at [center] on any [Canvas].
  static void drawMysticEyeOnCanvas(
    Canvas canvas,
    Offset center,
    double size,
    Color color, {
    Color? glowColor,
    bool simplified = false,
  }) {
    final glow = glowColor ?? color;
    final halfW = size * 0.48;
    final halfH = size * 0.28;
    final strokeW = (size * 0.085).clamp(1.2, 4.2);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    final eyePath = Path()
      ..moveTo(-halfW, 0)
      ..quadraticBezierTo(0, -halfH * 1.42, halfW, 0)
      ..quadraticBezierTo(0, halfH * 1.42, -halfW, 0)
      ..close();

    // Soft aura glow behind the eye contour
    if (!simplified && size >= 22) {
      canvas.drawPath(
        eyePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 2.2
          ..color = glow.withValues(alpha: 0.42)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
      );
    }

    // Translucent inner fill
    canvas.drawPath(
      eyePath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = glow.withValues(alpha: 0.14),
    );

    // Crisp almond contour
    canvas.drawPath(
      eyePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    // Iris circle
    final irisR = halfH * 0.72;
    canvas.drawCircle(
      Offset.zero,
      irisR,
      Paint()
        ..style = PaintingStyle.fill
        ..color = glow.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      Offset.zero,
      irisR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (strokeW * 0.85).clamp(1.0, 3.2)
        ..color = color,
    );

    // Luminous bindu / pupil center
    final pupilR = irisR * 0.44;
    canvas.drawCircle(
      Offset.zero,
      pupilR,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color,
    );

    // Delicate Ajna crown arc & reflection highlight on larger renders
    if (size >= 28) {
      canvas.drawCircle(
        Offset(-pupilR * 0.42, -pupilR * 0.42),
        (pupilR * 0.34).clamp(1.2, 3.8),
        Paint()
          ..style = PaintingStyle.fill
          ..color = Colors.white.withValues(alpha: 0.92),
      );
      final browPath = Path()
        ..moveTo(-halfW * 0.42, -halfH * 1.15)
        ..quadraticBezierTo(0, -halfH * 1.56, halfW * 0.42, -halfH * 1.15);
      canvas.drawPath(
        browPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeW * 0.65).clamp(1.0, 2.4)
          ..strokeCap = StrokeCap.round
          ..color = glow.withValues(alpha: 0.78),
      );
    }

    canvas.restore();
  }

  @override
  Widget build(BuildContext context) {
    if (isThirdEye(glyph)) {
      return SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MysticThirdEyePainter(
            color: color,
            glowColor: glowColor ?? color,
          ),
        ),
      );
    }

    final fontSize = glyph.length > 2 ? size * 0.56 : size * 0.88;
    return Text(
      glyph,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1.0,
        color: color,
        shadows: shadows,
      ),
    );
  }
}

class _MysticThirdEyePainter extends CustomPainter {
  final Color color;
  final Color glowColor;

  const _MysticThirdEyePainter({
    required this.color,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    NeomSacredGlyph.drawMysticEyeOnCanvas(
      canvas,
      Offset(size.width * 0.5, size.height * 0.5),
      size.shortestSide,
      color,
      glowColor: glowColor,
      simplified: size.shortestSide < 22,
    );
  }

  @override
  bool shouldRepaint(covariant _MysticThirdEyePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.glowColor != glowColor;
}
