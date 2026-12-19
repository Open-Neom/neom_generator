import 'package:flutter/material.dart';
import 'package:sint/sint.dart';

import '../../engine/neom_breath_engine.dart';
import '../../utils/constants/generator_translation_constants.dart';
import '../neom_generator_controller.dart';
import '../widgets/chamber_controls.dart';

class NeomBreathControlPanel extends StatelessWidget {
  final NeomGeneratorController? controller;
  const NeomBreathControlPanel({super.key, this.controller});

  SliderThemeData _slimSlider(BuildContext context) =>
      SliderTheme.of(context).copyWith(
        trackHeight: 2.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
        activeTrackColor: const Color(0xFF80CBC4),
        inactiveTrackColor: Colors.white12,
        thumbColor: const Color(0xFF80CBC4),
      );

  @override
  Widget build(BuildContext context) {
    final control = controller ?? Sint.find<NeomGeneratorController>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: SliderTheme(
        data: _slimSlider(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    GeneratorTranslationConstants.breathing.tr,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.air_rounded, size: 15, color: Colors.white38),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              child: Obx(
                () => DropdownButtonHideUnderline(
                  child: DropdownButton<NeomBreathMode>(
                    value: control.breathMode.value,
                    isExpanded: true,
                    itemHeight: null,
                    dropdownColor: const Color(0xFF141624),
                    icon: const Icon(
                      Icons.expand_more,
                      size: 16,
                      color: Colors.white54,
                    ),
                    items: NeomBreathMode.values.map((mode) {
                      return DropdownMenuItem(
                        value: mode,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            mode.translationKey.tr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) control.setBreathMode(v);
                    },
                  ),
                ),
              ),
            ),
            Obx(() {
              if (control.breathMode.value == NeomBreathMode.off) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 6),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.breathRateControl.tr,
                    '${control.breathRate.value.toStringAsFixed(1)} rpm',
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: 3,
                      max: 12,
                      value: control.breathRate.value,
                      onChanged: control.setBreathRate,
                    ),
                  ),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.breathDepthControl.tr,
                    '${(control.breathDepth.value * 100).round()}%',
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: 0,
                      max: 1,
                      value: control.breathDepth.value,
                      onChanged: control.setBreathDepth,
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
