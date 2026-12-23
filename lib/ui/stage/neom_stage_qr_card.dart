import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../domain/models/neom_stage_state.dart';
import '../widgets/cyberneom_neo_om_icon.dart';

/// Pure-Dart vector QR code widget (`package:qr`) with crisp contrast and an
/// optional centered Cyberneom **Neo-OM V12** emblem. Works identically on
/// Flutter Web WASM, iOS, Android, and Desktop with zero image decoding.
class NeomStageQrCode extends StatelessWidget {
  final String data;
  final double size;
  final Color moduleColor;
  final Color backgroundColor;
  final bool showCenterEmblem;

  const NeomStageQrCode({
    super.key,
    required this.data,
    this.size = 128,
    this.moduleColor = const Color(0xFF060913),
    this.backgroundColor = Colors.white,
    this.showCenterEmblem = true,
  });

  @override
  Widget build(BuildContext context) {
    final qrCode = QrCode.fromData(
      data: data.isEmpty ? NeomStageState.defaultPromoUrl : data,
      errorCorrectLevel: QrErrorCorrectLevel.H,
    );
    final qrImage = QrImage(qrCode);

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all((size * 0.065).clamp(5.0, 12.0)),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular((size * 0.10).clamp(8.0, 16.0)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: _NeomQrMatrixPainter(
              qrImage: qrImage,
              moduleColor: moduleColor,
            ),
          ),
          if (showCenterEmblem && size >= 84)
            Container(
              width: size * 0.22,
              height: size * 0.22,
              padding: EdgeInsets.all(size * 0.025),
              decoration: BoxDecoration(
                color: const Color(0xFF060913),
                borderRadius: BorderRadius.circular(size * 0.055),
                border: Border.all(
                  color: const Color(0xFF38BDF8),
                  width: 1.2,
                ),
              ),
              child: CyberneomNeoOmIcon(
                size: size * 0.16,
                color: Colors.white,
                glowColor: const Color(0xFF38BDF8),
                glowSigma: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}

class _NeomQrMatrixPainter extends CustomPainter {
  final QrImage qrImage;
  final Color moduleColor;

  const _NeomQrMatrixPainter({
    required this.qrImage,
    required this.moduleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = qrImage.moduleCount;
    if (count <= 0) return;
    final cell = size.shortestSide / count;
    final offsetX = (size.width - cell * count) / 2;
    final offsetY = (size.height - cell * count) / 2;
    final paint = Paint()
      ..color = moduleColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(
              offsetX + x * cell,
              offsetY + y * cell,
              cell + 0.35,
              cell + 0.35,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NeomQrMatrixPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage || oldDelegate.moduleColor != moduleColor;
}

/// Sleek bottom-right promotional glass card rendered on Cyberneom Stage
/// screens (`?promo=1` or Kiosk mode) so passersby, studio guests, or concert
/// audiences can scan and immediately launch Cyberneom on their own phone.
class NeomStagePromoOverlay extends StatelessWidget {
  final NeomStageState state;
  final String locale;
  final String? overrideQrUrl;

  const NeomStagePromoOverlay({
    super.key,
    required this.state,
    required this.locale,
    this.overrideQrUrl,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = locale == 'es';
    final qrTarget = (overrideQrUrl != null && overrideQrUrl!.isNotEmpty)
        ? overrideQrUrl!
        : (state.promoUrl.isNotEmpty
              ? state.promoUrl
              : NeomStageState.defaultPromoUrl);
    final band = state.brainwaveBandLabel(locale);
    final freqLine = state.beatHz > 0.1
        ? '${state.rootHz.toStringAsFixed(0)} Hz · $band ${state.beatHz.toStringAsFixed(1)} Hz'
        : '${state.rootHz.toStringAsFixed(0)} Hz · $band';
    final cta = state.promoLabel.trim().isNotEmpty
        ? state.promoLabel.trim()
        : (isEs
              ? NeomStageState.defaultPromoLabelEs
              : NeomStageState.defaultPromoLabelEn);

    return Container(
      key: const ValueKey('neom-stage-promo-overlay'),
      constraints: const BoxConstraints(maxWidth: 368),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: const Color(0xCC070B16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.42),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 22,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const CyberneomNeoOmIcon(
                      size: 18,
                      color: Colors.white,
                      glowColor: Color(0xFF38BDF8),
                      glowSigma: 2,
                    ),
                    const Text(
                      'CYBERNEOM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF64FFDA).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(
                            0xFF64FFDA,
                          ).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        state.code.isEmpty ? 'LIVE' : state.code,
                        style: const TextStyle(
                          fontFamily: 'Courier',
                          color: Color(0xFF64FFDA),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  freqLine,
                  style: const TextStyle(
                    color: Color(0xFF64FFDA),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  cta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'cyberneom.xyz',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          NeomStageQrCode(data: qrTarget, size: 78, showCenterEmblem: false),
        ],
      ),
    );
  }
}
