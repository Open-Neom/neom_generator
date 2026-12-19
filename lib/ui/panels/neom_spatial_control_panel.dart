import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:sint/sint.dart';

import '../../utils/constants/generator_translation_constants.dart';
import '../../utils/enums/neom_spatial_mode.dart';
import '../neom_generator_controller.dart';
import '../widgets/chamber_controls.dart';

class NeomSpatialControlPanel extends StatelessWidget {
  final NeomGeneratorController? controller;
  const NeomSpatialControlPanel({super.key, this.controller});

  SliderThemeData _slimSlider(BuildContext context) =>
      SliderTheme.of(context).copyWith(
        trackHeight: 2.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
        activeTrackColor: AppColor.bondiBlue,
        inactiveTrackColor: Colors.white12,
        thumbColor: AppColor.bondiBlue,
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
                    GeneratorTranslationConstants.spatiality.tr,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.surround_sound,
                  size: 16,
                  color: Colors.white38,
                ),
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
                  child: DropdownButton<NeomSpatialMode>(
                    value: control.spatialMode.value,
                    isExpanded: true,
                    itemHeight: null,
                    dropdownColor: const Color(0xFF141624),
                    icon: const Icon(
                      Icons.expand_more,
                      size: 16,
                      color: Colors.white54,
                    ),
                    items: NeomSpatialMode.values
                        .map(
                          (mode) => DropdownMenuItem(
                            value: mode,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                mode.translationKey.tr,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (mode) {
                      if (mode != null) control.setSpatialMode(mode);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Obx(
              () => ChamberParameterLabel(
                GeneratorTranslationConstants.intensityControl.tr,
                '${(control.spatialIntensity.value * 100).round()}%',
              ),
            ),
            SizedBox(
              height: 26,
              child: Obx(
                () => Slider(
                  min: 0,
                  max: 1,
                  value: control.spatialIntensity.value,
                  semanticFormatterCallback: (value) =>
                      '${GeneratorTranslationConstants.intensityControl.tr}: ${(value * 100).round()}%',
                  onChanged: control.setSpatialIntensity,
                ),
              ),
            ),
            Obx(() {
              if (control.spatialMode.value != NeomSpatialMode.orbit) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(color: Colors.white10, height: 12),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.orbitSpeedControl.tr,
                    control.orbitSpeed.value.toStringAsFixed(2),
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: .01,
                      max: 1,
                      value: control.orbitSpeed.value,
                      semanticFormatterCallback: (value) =>
                          '${GeneratorTranslationConstants.orbitSpeedControl.tr}: ${value.toStringAsFixed(2)}',
                      onChanged: control.setOrbitSpeed,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        GeneratorTranslationConstants.directionControl.tr,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                      _directionButton(
                        icon: Icons.rotate_left,
                        label:
                            GeneratorTranslationConstants.orbitLeftControl.tr,
                        active: control.orbitDirection.value == -1,
                        onPressed: () => control.setOrbitDirection(-1),
                      ),
                      _directionButton(
                        icon: Icons.rotate_right,
                        label:
                            GeneratorTranslationConstants.orbitRightControl.tr,
                        active: control.orbitDirection.value == 1,
                        onPressed: () => control.setOrbitDirection(1),
                      ),
                    ],
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _directionButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onPressed,
  }) => Semantics(
    selected: active,
    child: IconButton(
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      padding: EdgeInsets.zero,
      tooltip: label,
      onPressed: onPressed,
      color: active ? AppColor.bondiBlue : Colors.white54,
      style: IconButton.styleFrom(
        backgroundColor: active
            ? AppColor.bondiBlue.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
      ),
      icon: Icon(icon, size: 17),
    ),
  );
}
