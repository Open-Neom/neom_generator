import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:sint/sint.dart';

import '../../engine/neom_modulator_engine.dart';
import '../../utils/constants/generator_translation_constants.dart';
import '../neom_generator_controller.dart';
import '../widgets/chamber_controls.dart';

class NeomModulationControlPanel extends StatelessWidget {
  final NeomGeneratorController? controller;
  const NeomModulationControlPanel({super.key, this.controller});

  SliderThemeData _slimSlider(BuildContext context, Color accent) =>
      SliderTheme.of(context).copyWith(
        trackHeight: 2.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
        activeTrackColor: accent,
        inactiveTrackColor: Colors.white12,
        thumbColor: accent,
      );

  @override
  Widget build(BuildContext context) {
    final control = controller ?? Sint.find<NeomGeneratorController>();
    final sliderTheme = _slimSlider(context, AppColor.bondiBlue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: SliderTheme(
        data: sliderTheme,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(
              GeneratorTranslationConstants.isochronicPulse.tr,
              Obx(
                () => Transform.scale(
                  scale: 0.78,
                  alignment: Alignment.centerRight,
                  child: Switch(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    value: control.isIsochronicEnabled.value,
                    onChanged: control.setIsochronicEnabled,
                  ),
                ),
              ),
            ),
            Obx(() {
              if (!control.isIsochronicEnabled.value) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 2),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.frequency.tr,
                    '${control.isochronicFreq.value.toStringAsFixed(1)} Hz',
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: .5,
                      max: 40,
                      label:
                          '${control.isochronicFreq.value.toStringAsFixed(1)} Hz',
                      semanticFormatterCallback: (value) =>
                          '${GeneratorTranslationConstants.frequency.tr}: ${value.toStringAsFixed(1)} Hz',
                      value: control.isochronicFreq.value,
                      onChanged: control.setIsochronicFrequency,
                    ),
                  ),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.isochronicDuty.tr,
                    '${(control.isochronicDuty.value * 100).round()}%',
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: .1,
                      max: 1,
                      semanticFormatterCallback: (value) =>
                          '${GeneratorTranslationConstants.isochronicDuty.tr}: ${(value * 100).round()}%',
                      value: control.isochronicDuty.value,
                      onChanged: control.setIsochronicDuty,
                    ),
                  ),
                ],
              );
            }),
            const Divider(color: Colors.white10, height: 14),
            _header(
              GeneratorTranslationConstants.modulation.tr,
              Obx(
                () => Transform.scale(
                  scale: 0.78,
                  alignment: Alignment.centerRight,
                  child: Switch(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    value: control.isModulationEnabled.value,
                    onChanged: control.setModulationEnabled,
                  ),
                ),
              ),
            ),
            Obx(() {
              if (!control.isModulationEnabled.value) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<NeomModulationType>(
                        value: control.modulationType.value,
                        isExpanded: true,
                        itemHeight: null,
                        dropdownColor: const Color(0xFF141624),
                        icon: const Icon(
                          Icons.expand_more,
                          size: 16,
                          color: Colors.white54,
                        ),
                        items: NeomModulationType.values
                            .map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Text(
                                    type.translationKey.tr,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) control.setModulationType(value);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ChamberParameterLabel(
                    GeneratorTranslationConstants.intensityControl.tr,
                    '${(control.modulationDepth.value * 100).round()}%',
                  ),
                  SizedBox(
                    height: 26,
                    child: Slider(
                      min: 0,
                      max: 1,
                      value: control.modulationDepth.value,
                      semanticFormatterCallback: (value) =>
                          '${GeneratorTranslationConstants.intensityControl.tr}: ${(value * 100).round()}%',
                      onChanged: control.setModulationDepth,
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

  Widget _header(String title, Widget toggle) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(width: 6),
      Semantics(label: title, child: toggle),
    ],
  );
}
