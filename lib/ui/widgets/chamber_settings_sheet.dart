import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:sint/sint.dart';

import '../neom_generator_controller.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import 'chamber_cinema_view.dart';

/// Compact "Ajustes" sheet for Cámara Neom.
///
/// Consolidates visual wave toggles (Circuit Wave, Perimeter Wave), automatic
/// Propiarmonía Omming measurement, soft transitions, focus mode, and default
/// Living Experience 3D mode under a single clean AppBar button.
void showChamberSettingsSheet(
  BuildContext context,
  NeomGeneratorController controller,
) {
  final locale = Sint.locale?.languageCode ?? 'es';
  final isEs = locale == 'es';
  final visualModes = NeomSoundscapeVisualRegistry.availableModes;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    barrierColor: Colors.black.withValues(alpha: 0.30),
    constraints: const BoxConstraints(maxWidth: 460),
    backgroundColor: const Color(0xF50B0E1D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: Obx(() {
          final circuitOn = _safeBool(() => controller.showCircuitWave.value, true);
          final perimeterOn =
              _safeBool(() => controller.showPerimeterWave.value, true);
          final autoOmmingOn =
              _safeBool(() => controller.autoMeasureOmming.value, true);
          final opticalBreathOn =
              _safeBool(() => controller.opticalBreathEnabled.value, false);
          final opticalSupported =
              _safeBool(() => controller.opticalBreathTracker.isSupported, false);
          final softOn = _safeBool(() => controller.softTransitions.value, true);
          final focusOn = _safeBool(() => controller.focusMode.value, false);
          final preferredVisual = _safeVisualMode(controller);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    color: Color(0xFF64FFDA),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEs ? 'Ajustes de Cámara Neom' : 'Neom Chamber Settings',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _settingSwitchTile(
                key: const ValueKey('chamber-setting-circuit-wave'),
                icon: Icons.cable_rounded,
                accent: AppColor.bondiBlue,
                title: isEs ? 'Ondas de circuito (Circuit Wave)' : 'Circuit Wave',
                subtitle: isEs
                    ? 'Pulso lumínico conectado entre los paneles'
                    : 'Connected light pulse between dashboard panels',
                value: circuitOn,
                onChanged: (v) {
                  try {
                    controller.showCircuitWave.value = v;
                  } catch (_) {}
                },
              ),
              _settingSwitchTile(
                key: const ValueKey('chamber-setting-perimeter-wave'),
                icon: Icons.waves_rounded,
                accent: Colors.purpleAccent,
                title: isEs
                    ? 'Ondas perimetrales (Perimeter Wave)'
                    : 'Perimeter Wave',
                subtitle: isEs
                    ? 'Ondulación viva en los bordes de la cámara'
                    : 'Live waveform rippling along panel borders',
                value: perimeterOn,
                onChanged: (v) {
                  try {
                    controller.showPerimeterWave.value = v;
                  } catch (_) {}
                },
              ),
              _settingSwitchTile(
                key: const ValueKey('chamber-setting-auto-omming'),
                icon: Icons.self_improvement_rounded,
                accent: const Color(0xFF5CE1E6),
                title: isEs
                    ? 'Medir Omming y respiración (Mic)'
                    : 'Measure Omming & breathing (Mic)',
                subtitle: isEs
                    ? 'Registra Propiarmonía y cadencia respiratoria al dar Play (ideal con audífonos)'
                    : 'Tracks Propiarmonía & breathing cadence on Play (best with earbuds)',
                value: autoOmmingOn,
                onChanged: (v) {
                  try {
                    controller.autoMeasureOmming.value = v;
                  } catch (_) {}
                },
              ),
              if (opticalSupported)
                _settingSwitchTile(
                  key: const ValueKey('chamber-setting-optical-breath'),
                  icon: Icons.air_rounded,
                  accent: const Color(0xFF4FC3F7),
                  title: isEs
                      ? 'Respiración por Webcam (óptica local)'
                      : 'Webcam Breathing Sensor (local optical)',
                  subtitle: isEs
                      ? 'Mide tu ritmo respiratorio por movimiento del pecho en RAM · sin grabar ni subir video'
                      : 'Estimates breathing rate from chest motion locally in RAM · never recorded or uploaded',
                  value: opticalBreathOn,
                  onChanged: (_) {
                    try {
                      controller.toggleOpticalBreath();
                    } catch (_) {}
                  },
                ),
              _settingSwitchTile(
                key: const ValueKey('chamber-setting-soft-transitions'),
                icon: Icons.graphic_eq_rounded,
                accent: Colors.amberAccent,
                title: isEs
                    ? 'Transiciones suaves (Fade In / Out)'
                    : 'Soft transitions (Fade In / Out)',
                subtitle: isEs
                    ? 'Entrada y salida progresiva del sonido binaural'
                    : 'Gentle audio ramp on start and stop',
                value: softOn,
                onChanged: (v) {
                  try {
                    controller.setSoftTransitions(v);
                  } catch (_) {
                    try {
                      controller.softTransitions.value = v;
                    } catch (_) {}
                  }
                },
              ),
              _settingSwitchTile(
                key: const ValueKey('chamber-setting-focus-mode'),
                icon: Icons.center_focus_strong_rounded,
                accent: const Color(0xFF64FFDA),
                title: isEs
                    ? 'Modo enfoque (sin distracciones)'
                    : 'Focus mode (minimal cockpit)',
                subtitle: isEs
                    ? 'Oculta paneles laterales para sesiones limpias'
                    : 'Hides side panels for minimalist listening',
                value: focusOn,
                onChanged: (v) {
                  try {
                    controller.setFocusMode(v);
                  } catch (_) {}
                },
              ),
              if (visualModes.length > 1) ...[
                const SizedBox(height: 8),
                Text(
                  isEs
                      ? 'Experiencia Viva al pulsar Pantalla Completa'
                      : 'Default Living Experience on Fullscreen',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: visualModes.map((mode) {
                    final selected = preferredVisual == mode;
                    return ChoiceChip(
                      avatar: Icon(
                        mode.icon,
                        size: 14,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF64FFDA),
                      ),
                      label: Text(
                        mode.label(locale),
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: selected,
                      selectedColor:
                          const Color(0xFF64FFDA).withValues(alpha: 0.28),
                      backgroundColor: Colors.white10,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : Colors.white70,
                      ),
                      onSelected: (_) {
                        try {
                          controller.preferredLivingVisualMode.value = mode;
                        } catch (_) {}
                      },
                    );
                  }).toList(),
                ),
              ],
            ],
          );
        }),
      ),
    ),
  );
}

bool _safeBool(bool Function() reader, bool fallback) {
  try {
    return reader();
  } catch (_) {
    return fallback;
  }
}

NeomAmbientVisualMode _safeVisualMode(NeomGeneratorController controller) {
  try {
    return controller.preferredLivingVisualMode.value;
  } catch (_) {
    return NeomAmbientVisualMode.spatial3d;
  }
}

Widget _settingSwitchTile({
  Key? key,
  required IconData icon,
  required Color accent,
  required String title,
  required String subtitle,
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  return Container(
    key: key,
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.045),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: value ? accent.withValues(alpha: 0.35) : Colors.white10,
      ),
    ),
    child: Row(
      children: [
        Icon(icon, color: value ? accent : Colors.white38, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 10.5),
              ),
            ],
          ),
        ),
        Transform.scale(
          scale: 0.84,
          child: Switch.adaptive(
            activeThumbColor: accent,
            value: value,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}

/// Intuitive Fullscreen / Living Experience 3D launcher button positioned on the
/// right side of Cámara Neom's circular OM dial.
class ChamberDialFullscreenButton extends StatelessWidget {
  final NeomGeneratorController controller;
  final bool compact;

  const ChamberDialFullscreenButton({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    const accent = Color(0xFF64FFDA);

    return Tooltip(
      message: isEs
          ? 'Modo Inmersión · Pantalla completa inmersiva'
          : 'Immersion Mode · Fullscreen meditation',
      child: Material(
        key: const ValueKey('chamber-dial-fullscreen-living'),
        color: Colors.black.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setCinemaModeSafe(controller, true),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 7 : 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withValues(alpha: 0.55),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.18),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.fullscreen_rounded,
                  color: accent,
                  size: 20,
                ),
                if (!compact) ...[
                  const SizedBox(width: 4),
                  Text(
                    isEs ? 'Inmersión' : 'Immersion',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
