import 'package:flutter/material.dart';

/// Cyberneom's official geometric **Neo-OM (V12)** brand emblem rendered
/// natively via [CustomPainter] on a pure 3-axis equilateral lattice
/// (`0° · 60° · 120°`, equal gaps `G = G`, modular crown `L = 1.60u`).
///
/// Crisp at every resolution from `18px` sidebar icons to full-screen stage
/// projections without external image assets.
class CyberneomNeoOmIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color? glowColor;
  final double glowSigma;

  const CyberneomNeoOmIcon({
    super.key,
    this.size = 48,
    this.color = Colors.white,
    this.glowColor,
    this.glowSigma = 6,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: CyberneomNeoOmPainter(
          color: color,
          glowColor: glowColor,
          glowSigma: glowSigma,
        ),
      ),
    );
  }
}

class CyberneomNeoOmPainter extends CustomPainter {
  final Color color;
  final Color? glowColor;
  final double glowSigma;

  const CyberneomNeoOmPainter({
    this.color = Colors.white,
    this.glowColor,
    this.glowSigma = 6,
  });

  // Exact V12 verified polygons on 512x512 coordinate space (bbox 117.8..396.6 x 111.0..409.25).
  static const List<List<Offset>> _polygons = <List<Offset>>[
    // 1. Left "3" Spine (Upper arch + Waist + Lower bowl)
    <Offset>[
      Offset(134.08, 216.97),
      Offset(156.62, 177.94),
      Offset(210.87, 177.94),
      Offset(243.98, 235.29),
      Offset(206.11, 300.88),
      Offset(248.97, 375.11),
      Offset(238.78, 392.75),
      Offset(168.58, 392.75),
      Offset(132.09, 329.55),
      Offset(117.80, 337.80),
      Offset(159.05, 409.25),
      Offset(248.31, 409.25),
      Offset(268.02, 375.11),
      Offset(225.16, 300.88),
      Offset(263.03, 235.29),
      Offset(220.40, 161.44),
      Offset(147.09, 161.44),
      Offset(119.79, 208.72),
    ],
    // 2. Compact Bridge + Open Hexagonal Right Loop
    <Offset>[
      Offset(215.64, 309.13),
      Offset(252.29, 309.13),
      Offset(290.16, 243.54),
      Offset(344.42, 243.54),
      Offset(377.53, 300.88),
      Offset(337.44, 370.31),
      Offset(314.68, 370.31),
      Offset(294.14, 334.73),
      Offset(279.85, 342.98),
      Offset(305.15, 386.81),
      Offset(346.97, 386.81),
      Offset(396.58, 300.88),
      Offset(353.95, 227.04),
      Offset(280.64, 227.04),
      Offset(242.77, 292.63),
      Offset(215.64, 292.63),
    ],
    // 3. Symmetric Chandrabindu Crescent
    <Offset>[
      Offset(237.10, 133.44),
      Offset(261.55, 175.79),
      Offset(332.37, 175.79),
      Offset(356.83, 133.44),
      Offset(342.74, 133.44),
      Offset(325.33, 163.59),
      Offset(268.59, 163.59),
      Offset(251.18, 133.44),
    ],
    // 4. Parallel Nested Bindu
    <Offset>[
      Offset(256.84, 111.00),
      Offset(276.30, 144.71),
      Offset(325.26, 144.71),
      Offset(325.26, 133.91),
      Offset(282.54, 133.91),
      Offset(269.31, 111.00),
    ],
  ];

  // Tight optical bounding box of the 4 polygons inside 512x512 so the icon
  // fills the requested widget box generously (with ~6% optical padding).
  static const double _srcCenterX = 257.19;
  static const double _srcCenterY = 260.12;
  static const double _srcSpan = 318.0;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = size.shortestSide;
    if (dim <= 0) return;

    final scale = dim / _srcSpan;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);
    canvas.translate(-_srcCenterX, -_srcCenterY);

    final paths = <Path>[];
    for (final poly in _polygons) {
      final path = Path()..moveTo(poly.first.dx, poly.first.dy);
      for (var i = 1; i < poly.length; i++) {
        path.lineTo(poly[i].dx, poly[i].dy);
      }
      path.close();
      paths.add(path);
    }

    if (glowColor != null && glowSigma > 0) {
      final glowPaint = Paint()
        ..color = glowColor!.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowSigma / scale);
      for (final p in paths) {
        canvas.drawPath(p, glowPaint);
      }
    }

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final p in paths) {
      canvas.drawPath(p, fillPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CyberneomNeoOmPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.glowSigma != glowSigma;
}
