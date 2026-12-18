import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/models/neom_soundscape_preset.dart';

/// Real-time 60 FPS hypnotic Cosmic Nebula Vortex + Sacred Chakra/OM Mandala
/// painter driven directly by the live audio layers:
/// - [ommingLevel] (0..1): expands the central mandala and intensifies inner aura
/// - [instrumentPulse] (0..1): radiates luminous ripple shockwaves on Gong / Bowl / Flute strikes
/// - [beatPhase] (0..2π): subtle harmonic shimmer synced to the binaural beat
class NeomMandalaVortexPainter extends CustomPainter {
  final double timeSeconds;
  final Color primaryColor;
  final Color secondaryColor;
  final Color glowColor;
  final int petalCount;
  final NeomVortexStyle style;
  final String centerGlyph;
  final double ommingLevel;
  final double instrumentPulse;
  final double beatPhase;
  final bool simplified;

  const NeomMandalaVortexPainter({
    required this.timeSeconds,
    required this.primaryColor,
    required this.secondaryColor,
    required this.glowColor,
    required this.petalCount,
    required this.style,
    required this.centerGlyph,
    this.ommingLevel = 0.0,
    this.instrumentPulse = 0.0,
    this.beatPhase = 0.0,
    this.simplified = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    final maxR = sqrt(size.width * size.width + size.height * size.height) * 0.55;

    final breathScale = 1.0 + ommingLevel * 0.11 + sin(beatPhase) * 0.012;
    final auraBoost = (0.35 + ommingLevel * 0.45 + instrumentPulse * 0.35)
        .clamp(0.0, 1.0);

    // 1. Deep Cosmic Backdrop
    final bgPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        maxR,
        [
          primaryColor.withValues(alpha: 0.42 + ommingLevel * 0.14),
          Color.lerp(primaryColor, Colors.black, 0.72)!,
          const Color(0xFF04050B),
        ],
        const [0.0, 0.58, 1.0],
      );
    canvas.drawRect(Offset.zero & size, bgPaint);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // 2. Starfield Dust (subtle drifting cosmos)
    _drawStarfield(canvas, maxR);

    // 3. Swirling Energy Nebula / Vortex Filaments
    _drawCosmicVortex(canvas, minDim, auraBoost);

    // 4. Instrument Strike Shockwave Rings (Gong / Bowl / Flute pulse)
    if (instrumentPulse > 0.02) {
      _drawInstrumentShockwaves(canvas, minDim);
    }

    // 5. Outer Ambient Glow Halo behind Mandala
    final haloRadius = minDim * (0.34 + ommingLevel * 0.06);
    final haloPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        haloRadius,
        [
          glowColor.withValues(alpha: 0.34 + auraBoost * 0.25),
          primaryColor.withValues(alpha: 0.22),
          Colors.transparent,
        ],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawCircle(Offset.zero, haloRadius, haloPaint);

    // 6. Central Sacred Mandala Geometry
    canvas.save();
    canvas.scale(breathScale);
    switch (style) {
      case NeomVortexStyle.ajnaOm:
        _drawAjnaOmMandala(canvas, minDim, auraBoost);
        break;
      case NeomVortexStyle.lotusChakra:
        _drawLotusChakraMandala(canvas, minDim, auraBoost);
        break;
      case NeomVortexStyle.cosmicIris:
        _drawCosmicIrisMandala(canvas, minDim, auraBoost);
        break;
      case NeomVortexStyle.sacredStar:
        _drawSacredStarMandala(canvas, minDim, auraBoost);
        break;
      case NeomVortexStyle.auroraRing:
        _drawAuroraRingMandala(canvas, minDim, auraBoost);
        break;
    }

    // 7. Central Luminous Glyph (ॐ, लं, रं, यं, etc.)
    if (centerGlyph.isNotEmpty) {
      _drawCenterGlyph(canvas, minDim, auraBoost);
    }
    canvas.restore();

    canvas.restore();
  }

  void _drawStarfield(Canvas canvas, double maxR) {
    final starCount = simplified ? 24 : 72;
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < starCount; i++) {
      // Deterministic golden-angle phyllotaxis distribution
      final frac = (i + 0.5) / starCount;
      final r = sqrt(frac) * maxR * 0.96;
      final baseAngle = i * 2.399963229728653;
      final drift = timeSeconds * (0.015 + (i % 5) * 0.004);
      final angle = baseAngle + drift;
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(timeSeconds * 1.4 + i * 1.7));
      final starSize = (0.7 + (i % 4) * 0.45) * (simplified ? 0.8 : 1.0);

      final color = (i % 3 == 0)
          ? glowColor
          : (i % 3 == 1 ? secondaryColor : Colors.white);
      starPaint.color = color.withValues(alpha: (0.14 + 0.42 * twinkle).clamp(0.0, 0.75));
      canvas.drawCircle(
        Offset(cos(angle) * r, sin(angle) * r),
        starSize,
        starPaint,
      );
    }
  }

  void _drawCosmicVortex(Canvas canvas, double minDim, double auraBoost) {
    final arms = simplified ? 6 : 12;
    final steps = simplified ? 16 : 28;
    final maxVortexR = minDim * 0.62;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int a = 0; a < arms; a++) {
      final isSecondary = a.isOdd;
      final baseAngle = (2 * pi * a) / arms +
          timeSeconds * (isSecondary ? -0.14 : 0.18);
      final path = Path();

      for (int s = 0; s <= steps; s++) {
        final u = s / steps; // 0 (center) -> 1 (outer)
        final r = minDim * 0.14 + u * maxVortexR;
        final swirl = u * 2.15 * (isSecondary ? -1.0 : 1.0) +
            sin(u * pi * 3.0 - timeSeconds * 0.9 + a) * 0.16;
        final theta = baseAngle + swirl;
        final pt = Offset(cos(theta) * r, sin(theta) * r);
        if (s == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }

      final ribbonColor = isSecondary ? secondaryColor : primaryColor;
      strokePaint
        ..color = ribbonColor.withValues(
          alpha: ((isSecondary ? 0.16 : 0.24) + auraBoost * 0.16).clamp(0.0, 0.55),
        )
        ..strokeWidth = (isSecondary ? minDim * 0.028 : minDim * 0.044)
        ..maskFilter = simplified
            ? null
            : const ui.MaskFilter.blur(ui.BlurStyle.normal, 12);
      canvas.drawPath(path, strokePaint);
    }
  }

  void _drawInstrumentShockwaves(Canvas canvas, double minDim) {
    final progress = (1.0 - instrumentPulse).clamp(0.0, 1.0);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    for (int k = 0; k < 2; k++) {
      final wave = (progress + k * 0.18).clamp(0.0, 1.0);
      final radius = minDim * (0.16 + wave * 0.48);
      final alpha = ((1.0 - wave) * instrumentPulse * 0.65).clamp(0.0, 0.7);
      ringPaint
        ..color = glowColor.withValues(alpha: alpha)
        ..strokeWidth = (2.8 - wave * 1.8).clamp(0.8, 3.0);
      canvas.drawCircle(Offset.zero, radius, ringPaint);
    }
  }

  void _drawAjnaOmMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.285;
    final petals = petalCount.clamp(8, 24);

    // Outer rotating 16-petal dotted luminescent crown
    canvas.save();
    canvas.rotate(timeSeconds * 0.07);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.52,
      outerR: outerR,
      fillColor: primaryColor.withValues(alpha: 0.42),
      strokeColor: glowColor.withValues(alpha: 0.82),
      strokeWidth: simplified ? 1.0 : 1.7,
      withBeads: !simplified,
    );
    canvas.restore();

    // Classic 2-wing Ajna lateral lotus petals (left & right)
    final wingR = outerR * 0.74;
    final wingFill = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        wingR,
        [
          glowColor.withValues(alpha: 0.52),
          primaryColor.withValues(alpha: 0.78),
        ],
      );
    final wingStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = simplified ? 1.2 : 2.0;

    for (final dir in const [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(0, -wingR * 0.46)
        ..cubicTo(
          dir * wingR * 0.58,
          -wingR * 0.58,
          dir * wingR * 0.88,
          -wingR * 0.14,
          dir * wingR * 1.06,
          0,
        )
        ..cubicTo(
          dir * wingR * 0.88,
          wingR * 0.14,
          dir * wingR * 0.58,
          wingR * 0.58,
          0,
          wingR * 0.46,
        )
        ..close();
      canvas.drawPath(p, wingFill);
      canvas.drawPath(p, wingStroke);
    }

    // Core glowing circle + downward sacred triangle
    final coreR = outerR * 0.48;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);
    _drawTriangle(canvas, coreR * 0.78, downward: true, strokeColor: glowColor);
  }

  void _drawLotusChakraMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.29;
    final petals = petalCount.clamp(4, 24);

    // Outer gentle aura ring
    canvas.save();
    canvas.rotate(-timeSeconds * 0.05);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.45,
      outerR: outerR * 1.08,
      fillColor: secondaryColor.withValues(alpha: 0.18 + auraBoost * 0.12),
      strokeColor: secondaryColor.withValues(alpha: 0.45),
      strokeWidth: simplified ? 0.9 : 1.4,
      withBeads: false,
    );
    canvas.restore();

    // Primary lotus ring
    canvas.save();
    canvas.rotate(timeSeconds * 0.08);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.46,
      outerR: outerR * 0.95,
      fillColor: primaryColor.withValues(alpha: 0.56),
      strokeColor: glowColor.withValues(alpha: 0.90),
      strokeWidth: simplified ? 1.2 : 2.0,
      withBeads: !simplified && petals <= 16,
    );
    canvas.restore();

    // Inner sacred geometry (square for 4-petal root, triangle for solar, circle for others)
    final coreR = outerR * 0.48;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);
    if (petals == 4) {
      final sq = coreR * 0.62;
      final rect = Rect.fromCenter(center: Offset.zero, width: sq * 2, height: sq * 2);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = glowColor.withValues(alpha: 0.75)
          ..strokeWidth = simplified ? 1.1 : 1.8,
      );
      _drawTriangle(canvas, sq * 0.85, downward: true, strokeColor: secondaryColor);
    } else if (petals == 10) {
      _drawTriangle(canvas, coreR * 0.82, downward: true, strokeColor: Colors.white70);
    } else {
      canvas.drawCircle(
        Offset.zero,
        coreR * 0.78,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = glowColor.withValues(alpha: 0.6)
          ..strokeWidth = 1.4,
      );
    }
  }

  void _drawCosmicIrisMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.30;
    final fibers = simplified ? 32 : 72;
    final fiberPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Fiery outer rim
    canvas.drawCircle(
      Offset.zero,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = minDim * 0.022
        ..color = secondaryColor.withValues(alpha: 0.45 + auraBoost * 0.3)
        ..maskFilter = simplified
            ? null
            : const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
    );

    // Radial iris fibers pulsing with Omming
    for (int i = 0; i < fibers; i++) {
      final angle = (2 * pi * i) / fibers + timeSeconds * 0.04;
      final wave = 0.5 + 0.5 * sin(i * 0.7 + timeSeconds * 2.0);
      final rIn = outerR * (0.34 - ommingLevel * 0.04);
      final rOut = outerR * (0.86 + wave * 0.12);
      fiberPaint
        ..color = Color.lerp(primaryColor, glowColor, wave)!
            .withValues(alpha: 0.35 + auraBoost * 0.45)
        ..strokeWidth = simplified ? 1.0 : (1.1 + wave * 1.4);
      canvas.drawLine(
        Offset(cos(angle) * rIn, sin(angle) * rIn),
        Offset(cos(angle) * rOut, sin(angle) * rOut),
        fiberPaint,
      );
    }

    // Deep starry pupil
    final pupilR = outerR * (0.36 - ommingLevel * 0.04);
    canvas.drawCircle(
      Offset.zero,
      pupilR,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          pupilR,
          [const Color(0xFF02040A), primaryColor.withValues(alpha: 0.45)],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      pupilR,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = glowColor.withValues(alpha: 0.85)
        ..strokeWidth = 1.8,
    );
  }

  void _drawSacredStarMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.29;

    canvas.save();
    canvas.rotate(timeSeconds * 0.06);
    _drawPetalRing(
      canvas: canvas,
      count: petalCount.clamp(6, 24),
      innerR: outerR * 0.54,
      outerR: outerR,
      fillColor: primaryColor.withValues(alpha: 0.38),
      strokeColor: glowColor.withValues(alpha: 0.80),
      strokeWidth: simplified ? 1.0 : 1.6,
      withBeads: !simplified,
    );
    canvas.restore();

    final coreR = outerR * 0.54;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);

    // Interlocking upward & downward triangles (Shatkona / Sacred Star)
    canvas.save();
    canvas.rotate(-timeSeconds * 0.04);
    _drawTriangle(canvas, coreR * 0.88, downward: false, strokeColor: glowColor);
    _drawTriangle(canvas, coreR * 0.88, downward: true, strokeColor: secondaryColor);
    canvas.restore();
  }

  void _drawAuroraRingMandala(Canvas canvas, double minDim, double auraBoost) {
    final baseR = minDim * 0.28;
    final ringPaint = Paint()..style = PaintingStyle.stroke;

    for (int i = 0; i < 4; i++) {
      final phase = (timeSeconds * 0.18 + i * 0.25) % 1.0;
      final r = baseR * (0.55 + i * 0.18 + sin(timeSeconds * 0.6 + i) * 0.04);
      final alpha = (0.20 + (1.0 - phase) * 0.35 + auraBoost * 0.20).clamp(0.0, 0.8);
      ringPaint
        ..color = Color.lerp(primaryColor, glowColor, i / 3.0)!.withValues(alpha: alpha)
        ..strokeWidth = (3.0 - i * 0.5).clamp(1.0, 3.0);
      canvas.drawCircle(Offset.zero, r, ringPaint);
    }
    _drawGlowingCoreCircle(canvas, baseR * 0.46, auraBoost);
  }

  void _drawPetalRing({
    required Canvas canvas,
    required int count,
    required double innerR,
    required double outerR,
    required Color fillColor,
    required Color strokeColor,
    required double strokeWidth,
    required bool withBeads,
  }) {
    final halfSpan = pi / count;
    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = fillColor;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = strokeColor
      ..strokeWidth = strokeWidth;
    final beadPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.72);

    for (int i = 0; i < count; i++) {
      canvas.save();
      canvas.rotate((2 * pi * i) / count);
      final left = Offset(innerR * cos(-halfSpan * 0.92), innerR * sin(-halfSpan * 0.92));
      final right = Offset(innerR * cos(halfSpan * 0.92), innerR * sin(halfSpan * 0.92));
      final midR = (innerR + outerR) * 0.58;
      final ctrlL = Offset(midR * cos(-halfSpan * 0.78), midR * sin(-halfSpan * 0.78));
      final ctrlR = Offset(midR * cos(halfSpan * 0.78), midR * sin(halfSpan * 0.78));
      final tip = Offset(outerR, 0);

      final path = Path()
        ..moveTo(left.dx, left.dy)
        ..quadraticBezierTo(ctrlL.dx, ctrlL.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(ctrlR.dx, ctrlR.dy, right.dx, right.dy)
        ..close();

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, strokePaint);
      if (withBeads) {
        canvas.drawCircle(Offset(outerR * 0.80, 0), max(1.4, outerR * 0.022), beadPaint);
      }
      canvas.restore();
    }
  }

  void _drawGlowingCoreCircle(Canvas canvas, double r, double auraBoost) {
    final fillPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        r,
        [
          glowColor.withValues(alpha: 0.55 + auraBoost * 0.25),
          primaryColor.withValues(alpha: 0.88),
          Color.lerp(primaryColor, Colors.black, 0.35)!,
        ],
        const [0.0, 0.65, 1.0],
      );
    canvas.drawCircle(Offset.zero, r, fillPaint);
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white.withValues(alpha: 0.88)
        ..strokeWidth = simplified ? 1.2 : 2.2,
    );
  }

  void _drawTriangle(
    Canvas canvas,
    double radius, {
    required bool downward,
    required Color strokeColor,
  }) {
    final offsetAngle = downward ? pi / 2 : -pi / 2;
    final path = Path();
    for (int i = 0; i < 3; i++) {
      final a = offsetAngle + (2 * pi * i) / 3;
      final pt = Offset(cos(a) * radius, sin(a) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = strokeColor.withValues(alpha: 0.85)
        ..strokeWidth = simplified ? 1.1 : 1.9,
    );
  }

  void _drawCenterGlyph(Canvas canvas, double minDim, double auraBoost) {
    final isNumeric = centerGlyph.length > 2;
    final fontSize = (minDim * (isNumeric ? 0.062 : 0.115)).clamp(14.0, 72.0);
    final painter = TextPainter(
      text: TextSpan(
        text: centerGlyph,
        style: TextStyle(
          color: Colors.white.withValues(alpha: (0.88 + auraBoost * 0.12).clamp(0.0, 1.0)),
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          shadows: [
            Shadow(
              color: glowColor.withValues(alpha: 0.9),
              blurRadius: simplified ? 6 : 18,
            ),
            Shadow(
              color: primaryColor.withValues(alpha: 0.8),
              blurRadius: simplified ? 10 : 28,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(-painter.width * 0.5, -painter.height * 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant NeomMandalaVortexPainter old) {
    return old.timeSeconds != timeSeconds ||
        old.ommingLevel != ommingLevel ||
        old.instrumentPulse != instrumentPulse ||
        old.beatPhase != beatPhase ||
        old.primaryColor != primaryColor ||
        old.secondaryColor != secondaryColor ||
        old.glowColor != glowColor ||
        old.petalCount != petalCount ||
        old.style != style ||
        old.centerGlyph != centerGlyph;
  }
}

/// Compact decorative thumbnail rendering any [NeomSoundscapePreset]'s live
/// mandala art style for catalog cards.
class NeomMandalaThumbnail extends StatelessWidget {
  final NeomSoundscapePreset preset;
  final double size;

  const NeomMandalaThumbnail({
    super.key,
    required this.preset,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: NeomMandalaVortexPainter(
            timeSeconds: 1.6,
            primaryColor: Color(preset.primaryColorValue),
            secondaryColor: Color(preset.secondaryColorValue),
            glowColor: Color(preset.glowColorValue),
            petalCount: preset.petalCount,
            style: preset.visualStyle,
            centerGlyph: preset.centerGlyph,
            ommingLevel: 0.45,
            simplified: true,
          ),
        ),
      ),
    );
  }
}
