import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../neom_generator_controller.dart';
import 'chamber_controls.dart';

/// Compact post-session invitation shown after finishing a Cámara Neom session
/// (`>= 10s`) to invite the user to explore Cyberneom's Timeline, community,
/// neuroscience journal, and broader ecosystem beyond meditation.
class ChamberPostSessionInviteDialog extends StatelessWidget {
  final Duration elapsed;
  final double frequencyHz;
  final double beatHz;
  final String? ommingTime;

  const ChamberPostSessionInviteDialog({
    super.key,
    required this.elapsed,
    required this.frequencyHz,
    required this.beatHz,
    this.ommingTime,
  });

  /// Shows the invitation only when the user completed a meaningful session
  /// (`elapsed >= minDuration`). Safe for lightweight test fakes.
  static Future<void> showIfEligible(
    BuildContext context,
    NeomGeneratorController controller, {
    required Duration elapsed,
    Duration minDuration = const Duration(seconds: 10),
  }) async {
    if (!context.mounted || elapsed < minDuration) return;
    String? omming;
    try {
      final snap = controller.propiarmoniaSnapshot.value;
      if (snap.hasOmmingActivity) {
        omming = snap.formattedOmmingTime;
      }
    } catch (_) {}

    double hz = 432.0;
    double beat = 0.0;
    try {
      hz = controller.effectiveFrequency;
      beat = controller.currentBeat.value;
    } catch (_) {}

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ChamberPostSessionInviteDialog(
        elapsed: elapsed,
        frequencyHz: hz,
        beatHz: beat,
        ommingTime: omming,
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    return Dialog(
      key: const ValueKey('chamber-post-session-timeline-invite'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14182E), Color(0xFF0B0E1D)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColor.bondiBlue.withValues(alpha: 0.55),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColor.bondiBlue.withValues(alpha: 0.25),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.bondiBlue.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColor.bondiBlue.withValues(alpha: 0.55),
                  ),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF64FFDA),
                  size: 24,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isEs ? 'Sesión completada' : 'Session complete',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  _metricChip(
                    Icons.timer_outlined,
                    _formatDuration(elapsed),
                    AppColor.bondiBlue,
                  ),
                  _metricChip(
                    Icons.waves_rounded,
                    '${formatChamberFrequency(frequencyHz)} Hz'
                        '${beatHz > 0 ? ' · Δ${beatHz.toStringAsFixed(1)} Hz' : ''}',
                    const Color(0xFF64FFDA),
                  ),
                  if (ommingTime != null)
                    _metricChip(
                      Icons.self_improvement_rounded,
                      'ॐ $ommingTime',
                      const Color(0xFF00E676),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                isEs
                    ? '¿Quieres pasar al Timeline para explorar Cyberneom? Descubre sesiones de la comunidad, artículos de neurociencia, salas en vivo y herramientas más allá de la meditación.'
                    : 'Would you like to explore the Cyberneom Timeline? Discover community sessions, neuroscience articles, live rooms, and tools beyond meditation.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('chamber-invite-explore-timeline'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.bondiBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    Sint.offAllNamed(AppRouteConstants.home);
                  },
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: Text(
                    isEs ? 'Explorar el Timeline →' : 'Explore Timeline →',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                key: const ValueKey('chamber-invite-stay-chamber'),
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: Colors.white60),
                child: Text(
                  isEs ? 'Seguir en Cámara Neom' : 'Stay in Neom Chamber',
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricChip(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'Courier',
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
