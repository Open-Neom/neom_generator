import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:sint/sint.dart';

import '../../data/incienso_catalog.dart';
import '../../utils/constants/generator_translation_constants.dart';
import '../../utils/incienso_icons.dart';
import '../incienso/incienso_detail_sheet.dart';
import '../neom_generator_controller.dart';

class NeomNeuroStateControlPanel extends StatefulWidget {
  const NeomNeuroStateControlPanel({super.key});

  @override
  State<NeomNeuroStateControlPanel> createState() =>
      _NeomNeuroStateControlPanelState();
}

class _NeomNeuroStateControlPanelState
    extends State<NeomNeuroStateControlPanel> {
  NeomNeuroState _selectedFilter = NeomNeuroState.calm;

  static const _stateColors = {
    NeomNeuroState.sleep: Color(0xFF6C63FF),
    NeomNeuroState.calm: Color(0xFF4FC3F7),
    NeomNeuroState.neutral: AppColor.bondiBlue,
    NeomNeuroState.creativity: Color(0xFFAB47BC),
    NeomNeuroState.focus: Color(0xFF66BB6A),
    NeomNeuroState.integration: Color(0xFFFFB74D),
  };

  @override
  Widget build(BuildContext context) {
    final controller = Sint.find<NeomGeneratorController>();
    final locale = Sint.locale?.languageCode ?? 'es';
    final current = _selectedFilter;
    final color = _stateColors[current] ?? AppColor.bondiBlue;
    final related = InciensoCatalog.all
        .where((i) => i.targetState == current)
        .toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  GeneratorTranslationConstants.neuroharmony.tr.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Tooltip(
                message: GeneratorTranslationConstants.helpIncienso.tr,
                preferBelow: true,
                showDuration: const Duration(seconds: 8),
                child: Icon(
                  Icons.info_outline,
                  size: 13,
                  color: color.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: color.withValues(alpha: 0.35),
                width: 0.7,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<NeomNeuroState>(
                value: current,
                isExpanded: true,
                itemHeight: null,
                dropdownColor: const Color(0xFF141624),
                icon: Icon(Icons.expand_more, size: 16, color: color),
                items: NeomNeuroState.values.map((state) {
                  return DropdownMenuItem(
                    value: state,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        state.nameKey.tr,
                        style: TextStyle(
                          color: _stateColors[state] ?? Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedFilter = v);
                },
              ),
            ),
          ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 12,
                  color: color.withValues(alpha: 0.75),
                ),
                const SizedBox(width: 4),
                Text(
                  'INCIENSOS',
                  style: TextStyle(
                    color: color.withValues(alpha: 0.75),
                    fontSize: 9.5,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: related.map((incienso) {
                final name = incienso.getName(locale);
                return OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: color,
                    backgroundColor: color.withValues(alpha: 0.06),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    side: BorderSide(color: color.withValues(alpha: .28)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => InciensoDetailSheet.show(
                    context,
                    incienso,
                    () => controller.loadIncienso(incienso),
                  ),
                  icon: Icon(
                    InciensoIcons.resolve(incienso.iconCodePoint),
                    size: 13.5,
                  ),
                  label: Text(
                    incienso.isPro ? '$name · PRO' : name,
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
