import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';

import '../../utils/musical_note_helper.dart';

/// Compact live overlay pill displaying the nearest musical note, solfege,
/// cents deviation, and cycle period directly on the inline oscilloscope.
class OscilloscopeNoteBadge extends StatelessWidget {
  final double frequencyHz;
  final double beatHz;
  final double a4ReferenceHz;
  final bool showPeriod;

  const OscilloscopeNoteBadge({
    super.key,
    required this.frequencyHz,
    this.beatHz = 0.0,
    this.a4ReferenceHz = MusicalNoteHelper.standardA4,
    this.showPeriod = true,
  });

  static const Color _inTuneColor = Color(0xFF34D399);
  static const Color _offTuneColor = Color(0xFFFBBF24);

  @override
  Widget build(BuildContext context) {
    final note = MusicalNoteHelper.fromFrequency(
      frequencyHz,
      a4ReferenceHz: a4ReferenceHz,
    );
    if (note == null) return const SizedBox.shrink();

    final accent = note.isInTune ? _inTuneColor : _offTuneColor;
    final band = MusicalNoteHelper.eegBandLabel(beatHz);

    return IgnorePointer(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.music_note, color: accent, size: 12),
              const SizedBox(width: 3),
              Text(
                note.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Courier',
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                note.solfegeLabel,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                note.formattedCents,
                style: TextStyle(
                  color: accent,
                  fontFamily: 'Courier',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (showPeriod) ...[
                const SizedBox(width: 6),
                Text(
                  '${note.periodMs.toStringAsFixed(2)} ms',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontFamily: 'Courier',
                    fontSize: 9.5,
                  ),
                ),
              ],
              if (beatHz >= 0.05) ...[
                const SizedBox(width: 6),
                Text(
                  band.isNotEmpty
                      ? 'Δ ${beatHz.toStringAsFixed(1)} Hz · $band'
                      : 'Δ ${beatHz.toStringAsFixed(1)} Hz',
                  style: TextStyle(
                    color: AppColor.bondiBlue.withValues(alpha: 0.85),
                    fontFamily: 'Courier',
                    fontSize: 9.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
