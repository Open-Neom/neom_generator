import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/models/neom_soundscape_preset.dart';
import '../widgets/neom_sacred_glyph.dart';

/// Real-time 60 FPS hypnotic Cosmic Tunnel + Swirling Plasma Nebula +
/// Multi-Layered Counter-Rotating Sacred Mandala painter.
///
/// Actively alive at all times with:
/// - Expanding 3D-feel cosmic tunnel rings & outward streaming stardust
/// - 18 layered swirling plasma energy ribbons
/// - Rotating radiant sunbeam aura
/// - Counter-rotating sacred lotus geometry breathing with [ommingLevel]
/// - Luminous expanding shockwaves triggered by [instrumentPulse] (Gong / Bowl / Flute)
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
    final maxR = sqrt(size.width * size.width + size.height * size.height) * 0.56;

    // Continuous living breath even between Omming chants, amplified when Omming peaks
    final ambientBreath = 0.5 + 0.5 * sin(timeSeconds * 0.85);
    final activeBreath = (ambientBreath * 0.35 + ommingLevel * 0.65).clamp(0.0, 1.0);
    final breathScale =
        1.0 + activeBreath * 0.11 + instrumentPulse * 0.05 + sin(beatPhase) * 0.015;
    final auraBoost = (0.45 + activeBreath * 0.38 + instrumentPulse * 0.35)
        .clamp(0.0, 1.0);

    // 1. Vibrant Deep Cosmic Backdrop
    final bgPaint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        maxR,
        [
          primaryColor.withValues(alpha: 0.55 + activeBreath * 0.20),
          Color.lerp(primaryColor, secondaryColor, 0.25)!.withValues(alpha: 0.26),
          Color.lerp(primaryColor, Colors.black, 0.82)!,
          const Color(0xFF03040A),
        ],
        const [0.0, 0.35, 0.72, 1.0],
      );
    canvas.drawRect(Offset.zero & size, bgPaint);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // 2. Streaming Cosmic Stardust flowing outward with subtle spiral depth
    _drawCosmicStream(canvas, maxR);

    // 3. Expanding 3D-Feel Cosmic Light Tunnel Rings
    if (!simplified) {
      _drawEnergyTunnel(canvas, minDim, maxR, auraBoost);
    }

    // 4. Layered Counter-Rotating Plasma Vortex Ribbons
    _drawCosmicVortex(canvas, minDim, auraBoost);

    // 5. Rotating Luminous Sunbeam Aura Rays
    _drawAuraRays(canvas, minDim, auraBoost);

    // 6. Instrument Strike Shockwave Rings (Gong / Bowl / Flute pulse)
    if (instrumentPulse > 0.015) {
      _drawInstrumentShockwaves(canvas, minDim);
    }

    // 7. Radiant Multi-Stop Halo Behind Central Mandala
    final haloRadius = minDim * (0.39 + activeBreath * 0.07);
    final haloPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        haloRadius,
        [
          Colors.white.withValues(alpha: 0.20 + auraBoost * 0.16),
          glowColor.withValues(alpha: 0.44 + auraBoost * 0.24),
          secondaryColor.withValues(alpha: 0.22 + auraBoost * 0.14),
          Colors.transparent,
        ],
        const [0.0, 0.35, 0.68, 1.0],
      );
    canvas.drawCircle(Offset.zero, haloRadius, haloPaint);

    // 8. Central Counter-Rotating Sacred Mandala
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

    // 9. Central Luminous Sanskrit / Sacred Glyph
    if (centerGlyph.isNotEmpty) {
      _drawCenterGlyph(canvas, minDim, auraBoost);
    }
    canvas.restore();

    canvas.restore();
  }

  /// Stardust & luminous energy motes streaming radially outward with spiral twist.
  void _drawCosmicStream(Canvas canvas, double maxR) {
    final count = simplified ? 22 : 84;
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < count; i++) {
      final speed = 0.08 + (i % 7) * 0.018;
      final depth = ((i / count) + timeSeconds * speed) % 1.0;
      final r = (0.10 + depth * depth * 0.92) * maxR;
      final baseAngle = i * 2.399963229728653;
      final spiral = depth * 1.15 * (i.isEven ? 1.0 : -1.0) + timeSeconds * 0.09;
      final angle = baseAngle + spiral;

      // Fade smoothly in near core and out near edges
      final fade = sin(depth * pi);
      final twinkle = 0.55 + 0.45 * sin(timeSeconds * 2.4 + i * 1.3);
      final dotR = (0.7 + depth * 2.4) * (simplified ? 0.75 : 1.0);
      final col = (i % 3 == 0)
          ? glowColor
          : (i % 3 == 1 ? secondaryColor : Colors.white);

      paint.color = col.withValues(alpha: (fade * twinkle * 0.72).clamp(0.0, 0.85));
      canvas.drawCircle(Offset(cos(angle) * r, sin(angle) * r), dotR, paint);
    }
  }

  /// Expanding concentric light-tunnel waves giving hypnotic depth pull.
  void _drawEnergyTunnel(
    Canvas canvas,
    double minDim,
    double maxR,
    double auraBoost,
  ) {
    const ringCount = 7;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8);

    for (int i = 0; i < ringCount; i++) {
      final p = ((i / ringCount) + timeSeconds * 0.14) % 1.0;
      final radius = minDim * 0.14 + p * p * maxR * 0.95;
      final fade = sin(p * pi);
      final col = Color.lerp(glowColor, secondaryColor, p)!;
      paint
        ..color = col.withValues(alpha: (fade * (0.16 + auraBoost * 0.16)).clamp(0.0, 0.42))
        ..strokeWidth = 2.0 + p * 6.0;
      canvas.drawCircle(Offset.zero, radius, paint);
    }
  }

  /// Swirling layered plasma energy filaments around the sacred core.
  void _drawCosmicVortex(Canvas canvas, double minDim, double auraBoost) {
    final arms = simplified ? 8 : 18;
    final steps = simplified ? 16 : 30;
    final maxVortexR = minDim * 0.70;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int a = 0; a < arms; a++) {
      final layer = a % 3;
      final dir = layer == 1 ? -1.0 : 1.0;
      final rotSpeed = layer == 0 ? 0.28 : (layer == 1 ? -0.22 : 0.16);
      final baseAngle = (2 * pi * a) / arms + timeSeconds * rotSpeed;
      final path = Path();

      for (int s = 0; s <= steps; s++) {
        final u = s / steps;
        final r = minDim * 0.11 + u * maxVortexR;
        final swirl = u * (2.35 + layer * 0.35) * dir +
            sin(u * pi * 3.5 - timeSeconds * 1.45 + a) * 0.20;
        final theta = baseAngle + swirl;
        final pt = Offset(cos(theta) * r, sin(theta) * r);
        if (s == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }

      final ribbonColor = layer == 0
          ? primaryColor
          : (layer == 1 ? secondaryColor : glowColor);
      strokePaint
        ..color = ribbonColor.withValues(
          alpha: ((layer == 2 ? 0.18 : 0.28) + auraBoost * 0.18).clamp(0.0, 0.62),
        )
        ..strokeWidth = (layer == 2 ? minDim * 0.018 : minDim * 0.038)
        ..maskFilter = simplified
            ? null
            : const ui.MaskFilter.blur(ui.BlurStyle.normal, 11);
      canvas.drawPath(path, strokePaint);
    }
  }

  /// Rotating radiant rays pulsing behind the central mandala.
  void _drawAuraRays(Canvas canvas, double minDim, double auraBoost) {
    final rays = simplified ? 12 : 24;
    final innerR = minDim * 0.18;
    final outerR = minDim * (0.42 + auraBoost * 0.10);
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.rotate(-timeSeconds * 0.12);
    for (int i = 0; i < rays; i++) {
      final a = (2 * pi * i) / rays;
      final wave = 0.65 + 0.35 * sin(timeSeconds * 2.0 + i * 0.8);
      final len = outerR * (i.isEven ? 1.0 : 0.82) * wave;
      rayPaint
        ..color = (i.isEven ? glowColor : secondaryColor).withValues(
          alpha: (0.10 + auraBoost * 0.22).clamp(0.0, 0.42),
        )
        ..strokeWidth = simplified ? 1.0 : (i.isEven ? 2.4 : 1.4);
      canvas.drawLine(
        Offset(cos(a) * innerR, sin(a) * innerR),
        Offset(cos(a) * len, sin(a) * len),
        rayPaint,
      );
    }
    canvas.restore();
  }

  void _drawInstrumentShockwaves(Canvas canvas, double minDim) {
    final progress = (1.0 - instrumentPulse).clamp(0.0, 1.0);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    for (int k = 0; k < 3; k++) {
      final wave = (progress + k * 0.14).clamp(0.0, 1.0);
      final radius = minDim * (0.15 + wave * 0.56);
      final alpha = ((1.0 - wave) * instrumentPulse * 0.78).clamp(0.0, 0.85);
      ringPaint
        ..color = Color.lerp(Colors.white, glowColor, wave)!.withValues(alpha: alpha)
        ..strokeWidth = (3.4 - wave * 2.2).clamp(0.8, 3.6);
      canvas.drawCircle(Offset.zero, radius, ringPaint);
    }
  }

  void _drawAjnaOmMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.30;
    final petals = petalCount.clamp(8, 24);

    // Outer counter-rotating radiant halo petals
    canvas.save();
    canvas.rotate(-timeSeconds * 0.14);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.58,
      outerR: outerR * 1.12,
      fillColor: secondaryColor.withValues(alpha: 0.22 + auraBoost * 0.14),
      strokeColor: secondaryColor.withValues(alpha: 0.65),
      strokeWidth: simplified ? 0.9 : 1.5,
      withBeads: false,
    );
    canvas.restore();

    // Primary rotating 16-petal dotted luminescent crown
    canvas.save();
    canvas.rotate(timeSeconds * 0.18);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.48,
      outerR: outerR,
      fillColor: primaryColor.withValues(alpha: 0.55),
      strokeColor: glowColor.withValues(alpha: 0.92),
      strokeWidth: simplified ? 1.1 : 1.9,
      withBeads: !simplified,
    );
    canvas.restore();

    // Classic 2-wing Ajna lateral lotus petals gently breathing
    final wingR = outerR * (0.76 + sin(timeSeconds * 1.2) * 0.03);
    final wingFill = Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        wingR,
        [
          glowColor.withValues(alpha: 0.68),
          primaryColor.withValues(alpha: 0.86),
        ],
      );
    final wingStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = simplified ? 1.2 : 2.2;

    for (final dir in const [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(0, -wingR * 0.46)
        ..cubicTo(
          dir * wingR * 0.58,
          -wingR * 0.58,
          dir * wingR * 0.88,
          -wingR * 0.14,
          dir * wingR * 1.08,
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

    final coreR = outerR * 0.48;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);
    _drawTriangle(canvas, coreR * 0.80, downward: true, strokeColor: glowColor);
  }

  void _drawLotusChakraMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.30;
    final petals = petalCount.clamp(4, 24);

    // Outer counter-rotating flame/aura lotus
    canvas.save();
    canvas.rotate(-timeSeconds * 0.16);
    _drawPetalRing(
      canvas: canvas,
      count: petals * 2 > 24 ? petals : petals * 2,
      innerR: outerR * 0.52,
      outerR: outerR * 1.14,
      fillColor: secondaryColor.withValues(alpha: 0.24 + auraBoost * 0.14),
      strokeColor: secondaryColor.withValues(alpha: 0.68),
      strokeWidth: simplified ? 0.9 : 1.5,
      withBeads: false,
    );
    canvas.restore();

    // Primary lotus ring rotating smoothly
    canvas.save();
    canvas.rotate(timeSeconds * 0.20);
    _drawPetalRing(
      canvas: canvas,
      count: petals,
      innerR: outerR * 0.44,
      outerR: outerR * 0.98,
      fillColor: primaryColor.withValues(alpha: 0.64),
      strokeColor: glowColor.withValues(alpha: 0.95),
      strokeWidth: simplified ? 1.2 : 2.1,
      withBeads: !simplified && petals <= 16,
    );
    canvas.restore();

    // Inner sacred geometry
    final coreR = outerR * 0.48;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);
    canvas.save();
    canvas.rotate(-timeSeconds * 0.10);
    if (petals == 4) {
      final sq = coreR * 0.64;
      final rect = Rect.fromCenter(center: Offset.zero, width: sq * 2, height: sq * 2);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = glowColor.withValues(alpha: 0.85)
          ..strokeWidth = simplified ? 1.1 : 1.9,
      );
      _drawTriangle(canvas, sq * 0.85, downward: true, strokeColor: secondaryColor);
    } else if (petals == 10) {
      _drawTriangle(canvas, coreR * 0.84, downward: true, strokeColor: Colors.white);
    } else {
      canvas.drawCircle(
        Offset.zero,
        coreR * 0.80,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = glowColor.withValues(alpha: 0.78)
          ..strokeWidth = 1.6,
      );
    }
    canvas.restore();
  }

  void _drawCosmicIrisMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.31;
    final fibers = simplified ? 32 : 84;
    final fiberPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Fiery animated outer solar corona
    canvas.drawCircle(
      Offset.zero,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = minDim * 0.026
        ..color = secondaryColor.withValues(alpha: 0.52 + auraBoost * 0.32)
        ..maskFilter = simplified
            ? null
            : const ui.MaskFilter.blur(ui.BlurStyle.normal, 10),
    );

    // Living radial iris fibers pulsing outward
    for (int i = 0; i < fibers; i++) {
      final angle = (2 * pi * i) / fibers + timeSeconds * 0.14;
      final wave = 0.5 + 0.5 * sin(i * 0.65 + timeSeconds * 2.8);
      final rIn = outerR * (0.33 - ommingLevel * 0.05);
      final rOut = outerR * (0.84 + wave * 0.16);
      fiberPaint
        ..color = Color.lerp(primaryColor, glowColor, wave)!
            .withValues(alpha: 0.42 + auraBoost * 0.45)
        ..strokeWidth = simplified ? 1.0 : (1.2 + wave * 1.6);
      canvas.drawLine(
        Offset(cos(angle) * rIn, sin(angle) * rIn),
        Offset(cos(angle) * rOut, sin(angle) * rOut),
        fiberPaint,
      );
    }

    // Deep starry pupil
    final pupilR = outerR * (0.35 - ommingLevel * 0.04);
    canvas.drawCircle(
      Offset.zero,
      pupilR,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          pupilR,
          [const Color(0xFF02040A), primaryColor.withValues(alpha: 0.52)],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      pupilR,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = glowColor.withValues(alpha: 0.92)
        ..strokeWidth = 2.0,
    );
  }

  void _drawSacredStarMandala(Canvas canvas, double minDim, double auraBoost) {
    final outerR = minDim * 0.30;

    canvas.save();
    canvas.rotate(timeSeconds * 0.16);
    _drawPetalRing(
      canvas: canvas,
      count: petalCount.clamp(6, 24),
      innerR: outerR * 0.52,
      outerR: outerR * 1.05,
      fillColor: primaryColor.withValues(alpha: 0.48),
      strokeColor: glowColor.withValues(alpha: 0.88),
      strokeWidth: simplified ? 1.0 : 1.8,
      withBeads: !simplified,
    );
    canvas.restore();

    final coreR = outerR * 0.54;
    _drawGlowingCoreCircle(canvas, coreR, auraBoost);

    // Counter-rotating interlocking Shatkona triangles
    canvas.save();
    canvas.rotate(-timeSeconds * 0.14);
    _drawTriangle(canvas, coreR * 0.90, downward: false, strokeColor: glowColor);
    canvas.restore();
    canvas.save();
    canvas.rotate(timeSeconds * 0.14);
    _drawTriangle(canvas, coreR * 0.90, downward: true, strokeColor: secondaryColor);
    canvas.restore();
  }

  void _drawAuroraRingMandala(Canvas canvas, double minDim, double auraBoost) {
    final baseR = minDim * 0.29;
    final ringPaint = Paint()..style = PaintingStyle.stroke;

    for (int i = 0; i < 5; i++) {
      final phase = (timeSeconds * 0.22 + i * 0.20) % 1.0;
      final r = baseR * (0.50 + i * 0.16 + sin(timeSeconds * 1.1 + i) * 0.05);
      final alpha = (0.26 + (1.0 - phase) * 0.38 + auraBoost * 0.24).clamp(0.0, 0.88);
      ringPaint
        ..color = Color.lerp(primaryColor, glowColor, i / 4.0)!.withValues(alpha: alpha)
        ..strokeWidth = (3.4 - i * 0.45).clamp(1.2, 3.6);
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
      ..color = Colors.white.withValues(alpha: 0.85);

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
        canvas.drawCircle(Offset(outerR * 0.80, 0), max(1.5, outerR * 0.025), beadPaint);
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
          Colors.white.withValues(alpha: 0.35 + auraBoost * 0.20),
          glowColor.withValues(alpha: 0.65 + auraBoost * 0.22),
          primaryColor.withValues(alpha: 0.90),
          Color.lerp(primaryColor, Colors.black, 0.30)!,
        ],
        const [0.0, 0.32, 0.72, 1.0],
      );
    canvas.drawCircle(Offset.zero, r, fillPaint);
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = simplified ? 1.2 : 2.3,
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
        ..color = strokeColor.withValues(alpha: 0.90)
        ..strokeWidth = simplified ? 1.1 : 2.0,
    );
  }

  void _drawCenterGlyph(Canvas canvas, double minDim, double auraBoost) {
    if (NeomSacredGlyph.isThirdEye(centerGlyph)) {
      final eyeSize = (minDim * 0.16).clamp(18.0, 96.0);
      NeomSacredGlyph.drawMysticEyeOnCanvas(
        canvas,
        Offset.zero,
        eyeSize,
        Colors.white.withValues(alpha: (0.92 + auraBoost * 0.08).clamp(0.0, 1.0)),
        glowColor: glowColor,
        simplified: simplified,
      );
      return;
    }
    final isNumeric = centerGlyph.length > 2;
    final fontSize = (minDim * (isNumeric ? 0.064 : 0.12)).clamp(15.0, 78.0);
    final painter = TextPainter(
      text: TextSpan(
        text: centerGlyph,
        style: TextStyle(
          color: Colors.white.withValues(alpha: (0.90 + auraBoost * 0.10).clamp(0.0, 1.0)),
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          shadows: [
            Shadow(
              color: glowColor.withValues(alpha: 0.95),
              blurRadius: simplified ? 8 : 22,
            ),
            Shadow(
              color: primaryColor.withValues(alpha: 0.85),
              blurRadius: simplified ? 12 : 34,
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

/// Live gently animated miniature mandala artwork for catalog cards so the
/// Mantras sanctuary immediately feels vibrant and alive.
class NeomMandalaThumbnail extends StatefulWidget {
  final NeomSoundscapePreset preset;
  final double size;
  final bool animate;

  const NeomMandalaThumbnail({
    super.key,
    required this.preset,
    this.size = 72,
    this.animate = true,
  });

  @override
  State<NeomMandalaThumbnail> createState() => _NeomMandalaThumbnailState();
}

class _NeomMandalaThumbnailState extends State<NeomMandalaThumbnail>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 24),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: ctrl == null
            ? _buildPaint(1.6)
            : AnimatedBuilder(
                animation: ctrl,
                builder: (_, _) => _buildPaint(ctrl.value * 24.0),
              ),
      ),
    );
  }

  Widget _buildPaint(double t) {
    return CustomPaint(
      painter: NeomMandalaVortexPainter(
        timeSeconds: t,
        primaryColor: Color(widget.preset.primaryColorValue),
        secondaryColor: Color(widget.preset.secondaryColorValue),
        glowColor: Color(widget.preset.glowColorValue),
        petalCount: widget.preset.petalCount,
        style: widget.preset.visualStyle,
        centerGlyph: widget.preset.centerGlyph,
        ommingLevel: 0.45 + 0.25 * sin(t * 0.9),
        simplified: true,
      ),
    );
  }
}
