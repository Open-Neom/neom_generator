import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'neom_soundscape_visual_registry.dart';

/// Built-in 60 FPS pure-Dart frequency-, beat-, breath-, and Omming-reactive
/// visual scenes shared across Cámara Neom's center portal dial, full-canvas
/// ambient backdrop, Modo Inmersión, and the Living Sanctuary player.
class NeomReactiveVisualCanvas extends StatelessWidget {
  final NeomAmbientVisualState state;
  final bool simplified;

  const NeomReactiveVisualCanvas({
    super.key,
    required this.state,
    this.simplified = false,
  });

  @override
  Widget build(BuildContext context) {
    final CustomPainter painter = switch (state.mode) {
      NeomAmbientVisualMode.sacredGeometry => _SacredGeometryPainter(
        state: state,
        simplified: simplified,
      ),
      NeomAmbientVisualMode.aurora => _AuroraBorealisPainter(
        state: state,
        simplified: simplified,
      ),
      NeomAmbientVisualMode.waterRipples => _ZenWaterRipplesPainter(
        state: state,
        simplified: simplified,
      ),
      NeomAmbientVisualMode.cosmicNebula => _CosmicNebulaPainter(
        state: state,
        simplified: simplified,
      ),
      NeomAmbientVisualMode.harmonicTunnel => _HarmonicTunnelPainter(
        state: state,
        simplified: simplified,
      ),
      NeomAmbientVisualMode.neuralConstellation =>
        _NeuralConstellationPainter(
          state: state,
          simplified: simplified,
        ),
      _ => _SacredGeometryPainter(state: state, simplified: simplified),
    };

    return RepaintBoundary(
      child: CustomPaint(painter: painter, size: Size.infinite),
    );
  }
}

/// 1. GEOMETRÍA SAGRADA — Living Flower of Life + Metatron's Cube + harmonic
/// polygons whose symmetry order (5..12) responds continuously to `carrierHz`
/// and pulses gently with binaural `beatPhase` and vocal `ommingLevel`.
class _SacredGeometryPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _SacredGeometryPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    if (minDim <= 0) return;

    final t = state.timeSeconds;
    final hzNorm = ((state.carrierHz - 60.0) / 900.0).clamp(0.0, 1.0);
    final voice = state.userVoiceRms.clamp(0.0, 1.0);
    final omBoost = state.isUserOmming ? 1.0 : 0.0;
    final beatPulse = state.isPlaying ? (0.5 + 0.5 * sin(state.beatPhase)) : 0.25;
    final breath =
        0.90 +
        0.12 * state.breathValue +
        state.ommingLevel * 0.09 +
        voice * 0.22;
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = Color.lerp(
      state.glowColor,
      const Color(0xFF69F0AE),
      (omBoost * 0.48 + voice * 0.22).clamp(0.0, 0.7),
    )!;

    // Deep radial sanctuary background
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          minDim * 0.72,
          [
            Color.lerp(const Color(0xFF0A0F24), primary, 0.28)!,
            const Color(0xFF040610),
          ],
        ),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(breath);

    // Outer Flower of Life rings (6 inner + 12 outer circles)
    final petalR = minDim * 0.145;
    final circlePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = simplified ? 0.9 : 1.35
      ..color = glow.withValues(alpha: 0.28 + beatPulse * 0.16);

    canvas.save();
    canvas.rotate(t * (0.06 + hzNorm * 0.08) + state.userOrbitYaw * 0.6);
    canvas.drawCircle(Offset.zero, petalR, circlePaint);
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3;
      canvas.drawCircle(
        Offset(cos(a) * petalR, sin(a) * petalR),
        petalR,
        circlePaint,
      );
    }
    if (!simplified) {
      final outerCirclePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95
        ..color = primary.withValues(alpha: 0.26 + state.ommingLevel * 0.20);
      for (int i = 0; i < 12; i++) {
        final a = i * pi / 6;
        final dist = i.isEven ? petalR * 2.0 : petalR * 1.732;
        canvas.drawCircle(
          Offset(cos(a) * dist, sin(a) * dist),
          petalR,
          outerCirclePaint,
        );
      }
    }
    canvas.restore();

    // Frequency-driven harmonic star polygon (5 to 12 vertices)
    final sides = 5 + (hzNorm * 7).round().clamp(0, 7);
    final starR = minDim * 0.34;
    final vertices = <Offset>[];
    final rot = -t * 0.11 + state.userOrbitYaw * 0.4;
    for (int i = 0; i < sides; i++) {
      final a = rot + (2 * pi * i) / sides;
      vertices.add(Offset(cos(a) * starR, sin(a) * starR));
    }

    final metatronPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = simplified ? 0.8 : 1.1
      ..color = secondary.withValues(alpha: 0.22 + beatPulse * 0.18);

    // Connect Metatron chords
    final step = sides >= 8 ? 3 : 2;
    for (int i = 0; i < sides; i++) {
      final p1 = vertices[i];
      final p2 = vertices[(i + 1) % sides];
      final p3 = vertices[(i + step) % sides];
      canvas.drawLine(p1, p2, metatronPaint);
      canvas.drawLine(p1, p3, metatronPaint);
      if (!simplified) {
        final pOpp = vertices[(i + (sides ~/ 2)) % sides];
        canvas.drawLine(
          p1,
          pOpp,
          Paint()
            ..color = glow.withValues(alpha: 0.10 + state.ommingLevel * 0.12)
            ..strokeWidth = 0.7,
        );
      }
    }

    // Luminous pulsing vertex nodes
    for (int i = 0; i < sides; i++) {
      final wave = 0.5 + 0.5 * sin(state.beatPhase + i * 0.7);
      final pt = vertices[i];
      canvas.drawCircle(
        pt,
        (simplified ? 2.6 : 4.2) + wave * 2.2,
        Paint()..color = glow.withValues(alpha: 0.55 + wave * 0.42),
      );
      if (!simplified) {
        canvas.drawCircle(
          pt,
          10.0 + wave * 6.0,
          Paint()
            ..color = secondary.withValues(alpha: 0.14 + wave * 0.16)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
        );
      }
    }

    // Golden-ratio containment rings
    canvas.drawCircle(
      Offset.zero,
      starR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = glow.withValues(alpha: 0.48 + beatPulse * 0.25),
    );
    canvas.drawCircle(
      Offset.zero,
      starR * 1.07,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = secondary.withValues(alpha: 0.28),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SacredGeometryPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.binauralBeatHz != state.binauralBeatHz ||
      old.state.preset.id != state.preset.id;
}

/// 2. AURORA BOREAL — Translucent billowing curtains of northern light floating
/// over a serene starfield, modulated smoothly by `carrierHz` & `binauralBeatHz`.
class _AuroraBorealisPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _AuroraBorealisPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final t = state.timeSeconds;
    final hzNorm = ((state.carrierHz - 60.0) / 800.0).clamp(0.0, 1.0);
    final voice = state.userVoiceRms.clamp(0.0, 1.0);
    final beatFlow =
        0.35 + (state.binauralBeatHz.clamp(0.0, 20.0) / 25.0) + voice * 0.45;
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = Color.lerp(
      state.glowColor,
      const Color(0xFF69F0AE),
      (state.isUserOmming ? 0.5 : voice * 0.35).clamp(0.0, 0.65),
    )!;

    // Arctic midnight gradient
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [
            const Color(0xFF02040D),
            Color.lerp(const Color(0xFF071324), primary, 0.22)!,
            const Color(0xFF050816),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Twinkling starfield
    final starCount = simplified ? 24 : 72;
    for (int i = 0; i < starCount; i++) {
      final sx = ((i * 7919) % 1000) / 1000.0 * w;
      final sy = ((i * 6271) % 1000) / 1000.0 * h * 0.78;
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 1.4 + i * 1.9));
      canvas.drawCircle(
        Offset(sx, sy),
        (i % 4 == 0 ? 1.6 : 0.9),
        Paint()..color = Colors.white.withValues(alpha: twinkle * 0.55),
      );
    }

    // Flowing aurora curtains (4 layered harmonic ribbons)
    final ribbonCount = simplified ? 3 : 5;
    final steps = simplified ? 22 : 44;
    final palette = [
      glow,
      const Color(0xFF00E676),
      primary,
      secondary,
      const Color(0xFFBA68C8),
    ];

    for (int r = 0; r < ribbonCount; r++) {
      final frac = r / ribbonCount;
      final baseY = h * (0.28 + frac * 0.38);
      final ribbonH = h * (0.24 + 0.10 * state.breathValue + voice * 0.22);
      final color = palette[r % palette.length];
      final freqK = (1.6 + hzNorm * 2.2) + r * 0.45;
      final speed = t * (0.32 + r * 0.08) * beatFlow;

      final path = Path();
      final topPts = <Offset>[];
      final botPts = <Offset>[];

      for (int i = 0; i <= steps; i++) {
        final u = i / steps;
        final x = u * w;
        final wave1 = sin(u * pi * freqK + speed + r * 1.1);
        final wave2 = cos(u * pi * (freqK * 1.7) - speed * 0.7 + r);
        final yOffset = (wave1 * 0.65 + wave2 * 0.35) * h * 0.095;
        final swell = 0.7 + 0.3 * sin(u * pi * 2.0 + t * 0.6 + r);
        topPts.add(Offset(x, baseY + yOffset - ribbonH * 0.55 * swell));
        botPts.add(Offset(x, baseY + yOffset + ribbonH * 0.45 * swell));
      }

      path.moveTo(topPts.first.dx, topPts.first.dy);
      for (int i = 1; i < topPts.length; i++) {
        path.lineTo(topPts[i].dx, topPts[i].dy);
      }
      for (int i = botPts.length - 1; i >= 0; i--) {
        path.lineTo(botPts[i].dx, botPts[i].dy);
      }
      path.close();

      final alpha = (0.16 + state.ommingLevel * 0.14) * (1.0 - frac * 0.25);
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, baseY - ribbonH * 0.6),
            Offset(0, baseY + ribbonH * 0.5),
            [
              color.withValues(alpha: 0.0),
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.45),
              Colors.transparent,
            ],
            const [0.0, 0.35, 0.72, 1.0],
          )
          ..maskFilter = simplified
              ? null
              : const ui.MaskFilter.blur(ui.BlurStyle.normal, 14),
      );

      // Luminous shimmering crest line
      final crest = Path()..moveTo(topPts.first.dx, topPts.first.dy + ribbonH * 0.36);
      for (int i = 1; i < topPts.length; i++) {
        crest.lineTo(topPts[i].dx, topPts[i].dy + ribbonH * 0.36);
      }
      canvas.drawPath(
        crest,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = simplified ? 1.2 : 2.0
          ..color = color.withValues(alpha: 0.42 + state.ommingLevel * 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraBorealisPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.binauralBeatHz != state.binauralBeatHz ||
      old.state.preset.id != state.preset.id;
}

/// 3. ESTANQUE ZEN — Dual-source binaural water interference ripples across a
/// tranquil obsidian mirror pond; visibly shows Left & Right frequency harmony.
class _ZenWaterRipplesPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _ZenWaterRipplesPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    if (minDim <= 0) return;

    final t = state.timeSeconds;
    final hzFactor = ((state.carrierHz - 60.0) / 700.0).clamp(0.0, 1.0);
    final beat = state.binauralBeatHz.clamp(0.0, 40.0);
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = state.glowColor;

    // Deep water mirror surface
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          minDim * 0.78,
          [
            Color.lerp(const Color(0xFF061626), primary, 0.26)!,
            const Color(0xFF030712),
          ],
        ),
    );

    // Two harmonic emitters representing Left & Right binaural hemispheres
    final separation = beat > 0.1
        ? minDim * (0.14 + 0.04 * sin(t * 0.35))
        : 0.0;
    final leftSource = Offset(
      center.dx - separation * cos(state.userOrbitYaw),
      center.dy - separation * 0.25 * sin(t * 0.4),
    );
    final rightSource = Offset(
      center.dx + separation * cos(state.userOrbitYaw),
      center.dy + separation * 0.25 * sin(t * 0.4),
    );

    final ringCount = simplified ? 8 : 16;
    final maxR = max(size.width, size.height) * 0.72;
    final speedL = 0.22 + hzFactor * 0.26;
    final speedR = speedL + (beat * 0.008);

    void drawWaveFamily(Offset origin, double speed, Color col) {
      for (int i = 0; i < ringCount; i++) {
        final phase = ((i / ringCount) + t * speed) % 1.0;
        final radius = phase * maxR;
        final fade = sin(phase * pi);
        final alpha = fade * fade * (0.42 + state.ommingLevel * 0.26);
        if (alpha <= 0.01) continue;
        canvas.drawCircle(
          origin,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (simplified ? 1.1 : 1.8) * (1.2 - phase * 0.55)
            ..color = col.withValues(alpha: alpha.clamp(0.0, 0.85)),
        );
      }
    }

    drawWaveFamily(leftSource, speedL, glow);
    if (beat > 0.1) {
      drawWaveFamily(rightSource, speedR, secondary);
    } else {
      drawWaveFamily(center, speedL * 0.72, primary);
    }

    // Center standing-wave luminous shimmer ring pulsing to binaural beat & live voice
    final voice = state.userVoiceRms.clamp(0.0, 1.0);
    final beatGlow = 0.5 + 0.5 * sin(state.beatPhase);
    final standR = minDim * (0.18 + 0.08 * state.breathValue + voice * 0.16);
    canvas.drawCircle(
      center,
      standR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (simplified ? 1.6 : 2.8) + voice * 2.4
        ..color = (state.isUserOmming ? const Color(0xFF69F0AE) : Colors.white)
            .withValues(alpha: (0.18 + beatGlow * 0.26 + voice * 0.45).clamp(0.0, 0.95))
        ..maskFilter = simplified
            ? null
            : const ui.MaskFilter.blur(ui.BlurStyle.normal, 6),
    );
    if (voice > 0.04) {
      for (int k = 0; k < 2; k++) {
        final vr = standR * (1.18 + k * 0.24 + voice * 0.22);
        canvas.drawCircle(
          center,
          vr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6 - k * 0.5
            ..color = const Color(0xFF69F0AE)
                .withValues(alpha: (voice * (0.48 - k * 0.18)).clamp(0.0, 0.72)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ZenWaterRipplesPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.binauralBeatHz != state.binauralBeatHz ||
      old.state.preset.id != state.preset.id;
}

/// 4. NEBULOSA CÓSMICA — Multi-arm logarithmic spiral galaxy + volumetric
/// stardust + luminous singularity core orbiting with frequency & user drag.
class _CosmicNebulaPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _CosmicNebulaPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    if (minDim <= 0) return;

    final t = state.timeSeconds;
    final hzNorm = ((state.carrierHz - 60.0) / 900.0).clamp(0.0, 1.0);
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = state.glowColor;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF03040B),
    );

    // Deep nebula clouds
    final cloudR = minDim * 0.55;
    for (int c = 0; c < 3; c++) {
      final a = t * 0.09 + c * (2 * pi / 3) + state.userOrbitYaw;
      final offset = Offset(
        center.dx + cos(a) * minDim * 0.12,
        center.dy + sin(a) * minDim * 0.10,
      );
      final col = c == 0 ? primary : (c == 1 ? secondary : glow);
      canvas.drawCircle(
        offset,
        cloudR * (0.72 + 0.12 * state.breathValue),
        Paint()
          ..shader = ui.Gradient.radial(
            offset,
            cloudR,
            [
              col.withValues(alpha: 0.24 + state.ommingLevel * 0.14),
              col.withValues(alpha: 0.05),
              Colors.transparent,
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
    }

    // Logarithmic spiral galaxy arms (3 to 5 arms based on Hz)
    final arms = 3 + (hzNorm * 2.5).round();
    final starsPerArm = simplified ? 22 : 52;
    final maxR = minDim * 0.48;
    final baseRot = t * (0.16 + state.spatialIntensity * 0.18) + state.userOrbitYaw;
    final tiltY = (0.68 + 0.25 * cos(state.userOrbitPitch)).clamp(0.45, 1.0);

    for (int arm = 0; arm < arms; arm++) {
      final armOffset = (2 * pi * arm) / arms;
      for (int i = 1; i <= starsPerArm; i++) {
        final u = i / starsPerArm;
        final radius = pow(u, 0.85) * maxR;
        final twist = u * (3.2 + hzNorm * 2.2);
        final jitter = sin(i * 12.7 + arm * 4.3) * 0.18 * u;
        final angle = armOffset + twist + baseRot + jitter;
        final x = center.dx + cos(angle) * radius;
        final y = center.dy + sin(angle) * radius * tiltY;

        final twinkle = 0.5 + 0.5 * sin(state.beatPhase * 0.5 + i * 0.9 + arm);
        final starCol = Color.lerp(glow, secondary, u)!;
        final starR = (1.0 - u * 0.55) * (simplified ? 2.2 : 3.2) + twinkle * 0.9;
        canvas.drawCircle(
          Offset(x, y),
          starR,
          Paint()
            ..color = starCol.withValues(
              alpha: ((1.0 - u * 0.45) * (0.52 + twinkle * 0.42)).clamp(0.0, 1.0),
            ),
        );
      }
    }

    // Glowing galactic core (expands visibly when singing / humming)
    final voice = state.userVoiceRms.clamp(0.0, 1.0);
    final corePulse = 0.5 + 0.5 * sin(state.beatPhase);
    final coreR = minDim * (0.14 + corePulse * 0.03 + voice * 0.14);
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          coreR * 1.25,
          [
            Colors.white.withValues(
              alpha: (0.45 + state.ommingLevel * 0.25 + voice * 0.28).clamp(0.0, 0.98),
            ),
            (state.isUserOmming ? const Color(0xFF69F0AE) : glow)
                .withValues(alpha: (0.35 + voice * 0.35).clamp(0.0, 0.85)),
            Colors.transparent,
          ],
          const [0.0, 0.45, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _CosmicNebulaPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.preset.id != state.preset.id;
}

/// 5. PORTAL 3D — Infinite hypnotic toroidal light tunnel flying smoothly
/// inward, with harmonic ring geometry and pulse synced to `carrierHz` & beat.
class _HarmonicTunnelPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _HarmonicTunnelPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    if (minDim <= 0) return;

    final t = state.timeSeconds;
    final hzNorm = ((state.carrierHz - 60.0) / 850.0).clamp(0.0, 1.0);
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = state.glowColor;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          minDim * 0.72,
          [
            Color.lerp(const Color(0xFF0A0D20), glow, 0.16)!,
            const Color(0xFF02030A),
          ],
        ),
    );

    final ringCount = simplified ? 12 : 22;
    final sides = 6 + (hzNorm * 6).round().clamp(0, 6);
    final maxR = max(size.width, size.height) * 0.68;
    final flowSpeed = 0.28 + state.binauralBeatHz.clamp(0.0, 20.0) * 0.014;
    final swayX = sin(t * 0.45 + state.userOrbitYaw) * minDim * 0.05;
    final swayY = cos(t * 0.38 + state.userOrbitPitch) * minDim * 0.04;

    for (int i = 0; i < ringCount; i++) {
      final depth = ((i / ringCount) + t * flowSpeed) % 1.0; // 0 = far, 1 = near
      final zCurve = pow(depth, 2.2).toDouble();
      final r = minDim * 0.04 + zCurve * maxR;
      final cx = center.dx + swayX * (1.0 - depth);
      final cy = center.dy + swayY * (1.0 - depth);
      final rot = t * 0.22 + depth * 1.4;
      final col = Color.lerp(primary, glow, depth)!;
      final accentCol = Color.lerp(col, secondary, (0.5 + 0.5 * sin(depth * pi * 2 + state.beatPhase)) * 0.45)!;
      final alpha = (sin(depth * pi) * (0.52 + state.ommingLevel * 0.34)).clamp(0.0, 0.92);

      final path = Path();
      final voice = state.userVoiceRms.clamp(0.0, 1.0);
      final waveAmp = r * (0.04 + state.ommingLevel * 0.05 + voice * 0.10);
      final segs = simplified ? sides : sides * 3;
      for (int s = 0; s <= segs; s++) {
        final a = rot + (2 * pi * s) / segs;
        final harmonic = sin(a * sides + t * 1.6) * waveAmp;
        final pt = Offset(cx + cos(a) * (r + harmonic), cy + sin(a) * (r + harmonic));
        if (s == 0) {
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
          ..strokeWidth = (0.7 + depth * (simplified ? 1.8 : 2.8))
          ..color = accentCol.withValues(alpha: alpha),
      );
    }

    // Subtle radial perspective guide beams
    if (!simplified) {
      final beamPaint = Paint()
        ..strokeWidth = 0.7
        ..color = glow.withValues(alpha: 0.10);
      for (int b = 0; b < sides; b++) {
        final a = t * 0.22 + (2 * pi * b) / sides;
        canvas.drawLine(
          center,
          Offset(center.dx + cos(a) * maxR, center.dy + sin(a) * maxR),
          beamPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HarmonicTunnelPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.binauralBeatHz != state.binauralBeatHz ||
      old.state.preset.id != state.preset.id;
}

/// 6. RED NEURONAL — Rotating 3D-projected luminous neural constellation with
/// synaptic light pulses firing coherently to `beatPhase` and `ommingLevel`.
class _NeuralConstellationPainter extends CustomPainter {
  final NeomAmbientVisualState state;
  final bool simplified;

  const _NeuralConstellationPainter({
    required this.state,
    required this.simplified,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final minDim = min(size.width, size.height);
    if (minDim <= 0) return;

    final t = state.timeSeconds;
    final primary = state.primaryColor;
    final secondary = state.secondaryColor;
    final glow = state.glowColor;
    final hzNorm = ((state.carrierHz - 60.0) / 850.0).clamp(0.0, 1.0);

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          minDim * 0.72,
          [
            Color.lerp(const Color(0xFF0A1124), primary, 0.22)!,
            const Color(0xFF03050D),
          ],
        ),
    );

    // Fibonacci sphere points projected into 2D with smooth 3D rotation
    final voice = state.userVoiceRms.clamp(0.0, 1.0);
    final nodeCount = simplified ? 26 : 54;
    final radius = minDim * (0.37 + 0.04 * state.breathValue + voice * 0.09);
    final yaw = t * (0.18 + hzNorm * 0.14) + state.userOrbitYaw;
    final pitch = 0.28 * sin(t * 0.22) + state.userOrbitPitch;
    final cosY = cos(yaw);
    final sinY = sin(yaw);
    final cosP = cos(pitch);
    final sinP = sin(pitch);

    const goldenAngle = 2.399963229728653;
    final projected = <({Offset pos, double z, double pulse})>[];

    for (int i = 0; i < nodeCount; i++) {
      final y0 = 1.0 - (i / (nodeCount - 1)) * 2.0;
      final rSlice = sqrt(max(0.0, 1.0 - y0 * y0));
      final theta = goldenAngle * i;
      final x0 = cos(theta) * rSlice;
      final z0 = sin(theta) * rSlice;

      // Rotate around Y then X
      final x1 = x0 * cosY - z0 * sinY;
      final z1 = x0 * sinY + z0 * cosY;
      final y2 = y0 * cosP - z1 * sinP;
      final z2 = y0 * sinP + z1 * cosP;

      final perspective = 1.8 / (2.5 - z2);
      final pos = Offset(
        center.dx + x1 * radius * perspective,
        center.dy + y2 * radius * perspective,
      );
      final pulse = 0.5 + 0.5 * sin(state.beatPhase + i * 0.65);
      projected.add((pos: pos, z: z2, pulse: pulse));
    }

    // Synaptic connections between nearby projected nodes
    final maxDist = minDim * (simplified ? 0.26 : 0.22);
    final maxDistSq = maxDist * maxDist;

    for (int i = 0; i < projected.length; i++) {
      final a = projected[i];
      for (int j = i + 1; j < projected.length; j++) {
        final b = projected[j];
        final dx = a.pos.dx - b.pos.dx;
        final dy = a.pos.dy - b.pos.dy;
        final dSq = dx * dx + dy * dy;
        if (dSq > maxDistSq) continue;

        final proximity = 1.0 - sqrt(dSq) / maxDist;
        final depthFactor = (((a.z + b.z) * 0.5 + 1.0) * 0.5).clamp(0.15, 1.0);
        final fire = (a.pulse + b.pulse) * 0.5;
        final col = Color.lerp(primary, glow, fire)!;
        final alpha =
            (proximity * depthFactor * (0.28 + fire * 0.34 + state.ommingLevel * 0.20))
                .clamp(0.0, 0.85);
        canvas.drawLine(
          a.pos,
          b.pos,
          Paint()
            ..color = col.withValues(alpha: alpha)
            ..strokeWidth = 0.6 + fire * 1.1,
        );

        // Traveling synaptic light spark on strongest active links
        if (!simplified && fire > 0.82 && proximity > 0.45) {
          final sparkT = (t * 0.8 + i * 0.17) % 1.0;
          final sparkPos = Offset.lerp(a.pos, b.pos, sparkT)!;
          canvas.drawCircle(
            sparkPos,
            2.1,
            Paint()..color = secondary.withValues(alpha: 0.85),
          );
        }
      }
    }

    // Draw luminous neuron nodes (back-to-front intensity)
    for (final n in projected) {
      final depthAlpha = ((n.z + 1.1) * 0.48).clamp(0.18, 1.0);
      final nodeR = (1.8 + depthAlpha * 2.4) + n.pulse * 1.4;
      final col = Color.lerp(glow, secondary, n.pulse * 0.45)!;
      canvas.drawCircle(
        n.pos,
        nodeR,
        Paint()..color = col.withValues(alpha: (depthAlpha * 0.88).clamp(0.0, 1.0)),
      );
      if (!simplified && n.pulse > 0.72) {
        canvas.drawCircle(
          n.pos,
          nodeR * 2.6,
          Paint()
            ..color = glow.withValues(alpha: 0.16 * depthAlpha)
            ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NeuralConstellationPainter old) =>
      old.state.timeSeconds != state.timeSeconds ||
      old.state.carrierHz != state.carrierHz ||
      old.state.binauralBeatHz != state.binauralBeatHz ||
      old.state.preset.id != state.preset.id;
}
