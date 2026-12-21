import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_chamber_template.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/neom_soundscape_engine.dart';
import '../neom_generator_controller.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';
import 'chamber_center_portal.dart';
import 'chamber_cinema_view.dart';
import 'neom_sacred_glyph.dart';

/// Right-column Living Portal Studio for Cámara Neom Web.
///
/// Controls the centerpiece circular dial directly in place (zero second screen
/// required): lets the user swap the center visual animation (`Cibernético ॐ`,
/// `Espacio 3D`, `Mandala`, `Fractales`, `Cimática`, `NeuroFlocking`,
/// `NeuroMandala`), choose a sacred symbol & color aura to replace OM, and
/// gradually layer optional soundscape channels (`Omming`, `Ambiente`,
/// `Instrumento`) right on top of the pure frequency.
class ChamberInlineExperiencesPanel extends StatelessWidget {
  final NeomGeneratorController controller;

  const ChamberInlineExperiencesPanel({
    super.key,
    required this.controller,
  });

  bool _readBool(bool Function() reader) {
    try {
      return reader();
    } catch (_) {
      return false;
    }
  }

  double _readDouble(double Function() reader, double fallback) {
    try {
      return reader();
    } catch (_) {
      return fallback;
    }
  }

  T _readEnum<T>(T Function() reader, T fallback) {
    try {
      return reader();
    } catch (_) {
      return fallback;
    }
  }

  void _safeCall(VoidCallback fn) {
    try {
      fn();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 18;

    return Container(
      key: const ValueKey('chamber-web-inline-experiences'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(80),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header + Fullscreen Expand Button ──
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 13,
                color: Colors.amberAccent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isEs ? 'PORTAL & EXPERIENCIAS' : 'PORTAL & EXPERIENCES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    letterSpacing: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Tooltip(
                message: isEs
                    ? 'Modo Inmersión · Pantalla completa sin paneles'
                    : 'Immersion mode · Fullscreen without panels',
                child: InkWell(
                  key: const ValueKey('chamber-panel-expand-btn'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setCinemaModeSafe(controller, true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF64FFDA).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF64FFDA).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.fullscreen_rounded,
                          size: 13,
                          color: Color(0xFF64FFDA),
                        ),
                        if (!largeText) ...[
                          const SizedBox(width: 4),
                          Text(
                            isEs ? 'Inmersión' : 'Immersion',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Expanded(
            child: SingleChildScrollView(
              child: Obx(() {
                final activeMode = readCenterVisualMode(controller);
                final customSymbol = readUseCustomCenterSymbol(controller);
                final activePreset = readCenterPortalPreset(controller);
                final autoJourney = _readBool(
                  () => controller.autoJourneyEnabled.value,
                );
                String activeTplId = '';
                try {
                  activeTplId = controller.activeChamberTemplateId.value;
                } catch (_) {}

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── 0. Instant 1-Tap Complete Templates (Visual + Symbol + Hz + Sound) ──
                    _sectionLabel(
                      isEs ? 'TEMPLATES DE 1 CLIC' : '1-TAP TEMPLATES',
                    ),
                    const SizedBox(height: 5),
                    _buildQuickTemplatesWrap(
                      locale: locale,
                      activeTemplateId: activeTplId,
                    ),
                    const SizedBox(height: 10),

                    // ── 1. Center Dial Visual Scene Selector (13 templates + Auto-Journey!) ──
                    Row(
                      children: [
                        Expanded(
                          child: _sectionLabel(
                            isEs ? 'VISUALES VIVOS (13)' : 'LIVING VISUALS (13)',
                          ),
                        ),
                        Tooltip(
                          message: isEs
                              ? 'Viaje automático: cambia de escena suavemente cada 38 s'
                              : 'Auto-Journey: morph smoothly between scenes every 38 s',
                          child: InkWell(
                            key: const ValueKey('portal-auto-journey-toggle'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _safeCall(controller.toggleAutoJourney),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: autoJourney
                                    ? const Color(0xFF64FFDA)
                                        .withValues(alpha: 0.22)
                                    : Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: autoJourney
                                      ? const Color(0xFF64FFDA)
                                          .withValues(alpha: 0.85)
                                      : Colors.white12,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.all_inclusive_rounded,
                                    size: 11,
                                    color: autoJourney
                                        ? const Color(0xFF64FFDA)
                                        : Colors.white54,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    isEs ? 'Viaje' : 'Auto',
                                    style: TextStyle(
                                      color: autoJourney
                                          ? Colors.white
                                          : Colors.white54,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    _buildSceneGrid(
                      context: context,
                      locale: locale,
                      isEs: isEs,
                      activeMode: activeMode,
                    ),
                    const SizedBox(height: 10),

                    // ── 2. Center Symbol & Color Palette Selector ──
                    _sectionLabel(
                      isEs ? 'SÍMBOLO & COLORES' : 'SYMBOL & COLORS',
                    ),
                    const SizedBox(height: 5),
                    _buildSymbolWrap(
                      isEs: isEs,
                      locale: locale,
                      customSymbol: customSymbol,
                      activePreset: activePreset,
                    ),
                    const SizedBox(height: 10),

                    // ── 3. Gradual Sound Layers (start OFF; add one by one!) ──
                    _sectionLabel(
                      isEs ? 'CAPAS DE SONIDO' : 'SOUND LAYERS',
                    ),
                    const SizedBox(height: 5),
                    _buildGradualSoundLayers(
                      context: context,
                      locale: locale,
                      isEs: isEs,
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      color: Colors.white38,
      fontSize: 9.5,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _buildQuickTemplatesWrap({
    required String locale,
    required String activeTemplateId,
  }) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final tpl in NeomChamberTemplate.curated)
          Tooltip(
            message: tpl.subtitle(locale),
            child: InkWell(
              key: ValueKey('portal-template-${tpl.id}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _safeCall(() => controller.applyChamberTemplate(tpl)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: activeTemplateId == tpl.id
                      ? tpl.accent.withValues(alpha: 0.24)
                      : tpl.accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: activeTemplateId == tpl.id
                        ? tpl.accent.withValues(alpha: 0.92)
                        : tpl.accent.withValues(alpha: 0.30),
                    width: activeTemplateId == tpl.id ? 1.2 : 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(tpl.icon, size: 11.5, color: tpl.accent),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        tpl.label(locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: activeTemplateId == tpl.id
                              ? Colors.white
                              : Colors.white70,
                          fontSize: 9.8,
                          fontWeight: activeTemplateId == tpl.id
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSceneGrid({
    required BuildContext context,
    required String locale,
    required bool isEs,
    required NeomAmbientVisualMode? activeMode,
  }) {
    final scenes = <({
      Key key,
      IconData icon,
      String label,
      Color color,
      bool selected,
      VoidCallback onTap,
    })>[
      (
        key: const ValueKey('portal-scene-cybernetic'),
        icon: Icons.hub_rounded,
        label: isEs ? 'ॐ Cibernético' : 'ॐ Cybernetic',
        color: AppColor.bondiBlue,
        selected: activeMode == null,
        onTap: () => _safeCall(controller.resetToCyberneticOm),
      ),
      for (final mode in NeomAmbientVisualMode.values)
        (
          key: ValueKey('portal-scene-${mode.name}'),
          icon: mode.icon,
          label: mode.label(locale),
          color: mode.accentColor,
          selected: activeMode == mode,
          onTap: () => _safeCall(() => controller.setCenterVisualMode(mode)),
        ),
      (
        key: const ValueKey('portal-scene-breathing'),
        icon: Icons.air_rounded,
        label: isEs ? 'Respiración' : 'Breathing',
        color: const Color(0xFF80CBC4),
        selected: false,
        onTap: () => Sint.toNamed(
          AppRouteConstants.breathingFullscreen,
          arguments: controller.painterEngine,
        ),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleCol =
            constraints.maxWidth < 192 ||
            MediaQuery.textScalerOf(context).scale(12) > 18;
        final cols = singleCol ? 1 : 2;
        final tileWidth =
            ((constraints.maxWidth - (cols - 1) * 4) / cols).clamp(84.0, 400.0);

        return Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final s in scenes)
              SizedBox(
                width: tileWidth,
                child: InkWell(
                  key: s.key,
                  borderRadius: BorderRadius.circular(8),
                  onTap: s.onTap,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: s.selected
                          ? s.color.withValues(alpha: 0.24)
                          : s.color.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: s.selected
                            ? s.color.withValues(alpha: 0.90)
                            : s.color.withValues(alpha: 0.26),
                        width: s.selected ? 1.3 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(s.icon, size: 12.5, color: s.color),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            s.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: s.selected ? Colors.white : Colors.white70,
                              fontSize: 10,
                              fontWeight: s.selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSymbolWrap({
    required bool isEs,
    required String locale,
    required bool customSymbol,
    required NeomSoundscapePreset activePreset,
  }) {
    final omSelected = !customSymbol;
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        // Default first symbol: iconic OM (usable over Cybernetic OR any live visual!)
        InkWell(
          key: const ValueKey('portal-symbol-om-default'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _safeCall(controller.selectOmSymbol),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: omSelected
                  ? AppColor.bondiBlue.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: omSelected
                    ? AppColor.bondiBlue
                    : AppColor.bondiBlue.withValues(alpha: 0.35),
                width: omSelected ? 1.3 : 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ॐ',
                  style: TextStyle(
                    color: omSelected ? Colors.white : AppColor.bondiBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'OM',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: omSelected ? Colors.white : Colors.white70,
                      fontSize: 10,
                      fontWeight:
                          omSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final preset in NeomSoundscapeCatalog.all)
          Builder(
            builder: (_) {
              final selected = customSymbol && activePreset.id == preset.id;
              final glow = Color(preset.glowColorValue);
              final shortName =
                  preset.getName(locale).split('·').first.trim();
              return InkWell(
                key: ValueKey('portal-symbol-${preset.id}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => _safeCall(
                  () => controller.selectCenterSymbolPreset(preset),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? glow.withValues(alpha: 0.26)
                        : Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? glow
                          : glow.withValues(alpha: 0.28),
                      width: selected ? 1.2 : 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NeomSacredGlyph(
                        glyph: preset.centerGlyph,
                        size: 13.5,
                        color: selected ? Colors.white : glow,
                        glowColor: glow,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          shortName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? Colors.white : Colors.white70,
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildGradualSoundLayers({
    required BuildContext context,
    required String locale,
    required bool isEs,
  }) {
    final omOn = _readBool(() => controller.ambientOmmingEnabled.value);
    final airOn = _readBool(() => controller.ambientAirEnabled.value);
    final instOn = _readBool(() => controller.ambientInstrumentEnabled.value);
    final harmOn = _readBool(() => controller.ambientHarmonicEnabled.value);
    final pulseOn = _readBool(() => controller.ambientPulseEnabled.value);
    final spkOn = _readBool(() => controller.ambientSparkleEnabled.value);

    final mantra = _readEnum(
      () => controller.ambientMantra.value,
      NeomMantraVoice.om,
    );
    final air = _readEnum(
      () => controller.ambientAtmosphere.value,
      NeomAtmosphereType.cosmicWind,
    );
    final inst = _readEnum(
      () => controller.ambientInstrument.value,
      NeomInstrumentType.tibetanGong,
    );
    final harm = _readEnum(
      () => controller.ambientHarmonic.value,
      NeomHarmonicPadType.tanpura,
    );
    final pulse = _readEnum(
      () => controller.ambientPulse.value,
      NeomOrganicPulseType.heartbeat,
    );
    final sparkle = _readEnum(
      () => controller.ambientSparkle.value,
      NeomSparkleLayerType.caveDrops,
    );

    final omMix = _readDouble(() => controller.ambientOmmingMix.value, 0.55);
    final airMix = _readDouble(() => controller.ambientAirMix.value, 0.35);
    final instMix = _readDouble(
      () => controller.ambientInstrumentMix.value,
      0.50,
    );
    final harmMix = _readDouble(() => controller.ambientHarmonicMix.value, 0.48);
    final pulseMix = _readDouble(() => controller.ambientPulseMix.value, 0.44);
    final spkMix = _readDouble(() => controller.ambientSparkleMix.value, 0.42);

    final sliderTheme = SliderTheme.of(context).copyWith(
      trackHeight: 2.2,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.5),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 9),
    );

    Widget cycleBtn({
      required Color color,
      required String tooltip,
      required VoidCallback onPressed,
    }) {
      return IconButton(
        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        icon: Icon(Icons.sync_rounded, size: 12.5, color: color),
        onPressed: onPressed,
      );
    }

    Widget layerCard({
      required Key key,
      required IconData icon,
      required String label,
      required bool active,
      required Color color,
      required double mix,
      required VoidCallback onToggle,
      required ValueChanged<double> onMix,
      VoidCallback? onCycle,
      Widget? trailing,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? color.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.10),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: key,
                    borderRadius: BorderRadius.circular(8),
                    onTap: onToggle,
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 13,
                          color: active ? color : Colors.white54,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active ? Colors.white : Colors.white60,
                              fontSize: 10.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (active && onCycle != null)
                  cycleBtn(
                    color: color.withValues(alpha: 0.9),
                    tooltip: isEs ? 'Cambiar timbre' : 'Switch voice',
                    onPressed: onCycle,
                  ),
                ?trailing,
                const SizedBox(width: 3),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? color.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      active ? 'ON' : 'OFF',
                      style: TextStyle(
                        color: active ? color : Colors.white38,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (active)
              SizedBox(
                height: 20,
                child: SliderTheme(
                  data: sliderTheme.copyWith(
                    activeTrackColor: color,
                    thumbColor: color,
                    inactiveTrackColor: Colors.white12,
                  ),
                  child: Slider(
                    min: 0.05,
                    max: 1.0,
                    value: mix.clamp(0.05, 1.0),
                    onChanged: onMix,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        layerCard(
          key: const ValueKey('chamber-layer-omming'),
          icon: Icons.record_voice_over_rounded,
          label: omOn ? '${mantra.glyph} ${mantra.label}' : 'Omming',
          active: omOn,
          color: const Color(0xFFBA68C8),
          mix: omMix,
          onToggle: () => _safeCall(controller.toggleAmbientOmming),
          onMix: (v) => _safeCall(() => controller.setAmbientOmmingMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientMantra),
        ),
        layerCard(
          key: const ValueKey('chamber-layer-air'),
          icon: Icons.air_rounded,
          label: airOn ? air.label(locale) : (isEs ? 'Ambiente' : 'Ambience'),
          active: airOn,
          color: Colors.cyanAccent,
          mix: airMix,
          onToggle: () => _safeCall(controller.toggleAmbientAir),
          onMix: (v) => _safeCall(() => controller.setAmbientAirMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientAtmosphere),
        ),
        layerCard(
          key: const ValueKey('chamber-layer-instrument'),
          icon: Icons.music_note_rounded,
          label: instOn
              ? inst.label(locale)
              : (isEs ? 'Instrumento' : 'Instrument'),
          active: instOn,
          color: const Color(0xFFFFB74D),
          mix: instMix,
          onToggle: () => _safeCall(controller.toggleAmbientInstrument),
          onMix: (v) => _safeCall(() => controller.setAmbientInstrumentMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientInstrument),
          trailing: IconButton(
            constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
            padding: EdgeInsets.zero,
            tooltip: isEs ? 'Sonar ahora' : 'Strike now',
            icon: const Icon(
              Icons.notifications_active_rounded,
              size: 13,
              color: Color(0xFFFFB74D),
            ),
            onPressed: () => _safeCall(controller.strikeAmbientInstrument),
          ),
        ),
        layerCard(
          key: const ValueKey('chamber-layer-harmonic'),
          icon: Icons.graphic_eq_rounded,
          label: harmOn
              ? harm.label(locale)
              : (isEs ? 'Armónicos' : 'Harmonics'),
          active: harmOn,
          color: const Color(0xFF64B5F6),
          mix: harmMix,
          onToggle: () => _safeCall(controller.toggleAmbientHarmonic),
          onMix: (v) => _safeCall(() => controller.setAmbientHarmonicMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientHarmonic),
        ),
        layerCard(
          key: const ValueKey('chamber-layer-pulse'),
          icon: Icons.favorite_border_rounded,
          label: pulseOn ? pulse.label(locale) : (isEs ? 'Pulso' : 'Pulse'),
          active: pulseOn,
          color: const Color(0xFFFF8A80),
          mix: pulseMix,
          onToggle: () => _safeCall(controller.toggleAmbientPulse),
          onMix: (v) => _safeCall(() => controller.setAmbientPulseMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientPulse),
        ),
        layerCard(
          key: const ValueKey('chamber-layer-sparkle'),
          icon: Icons.auto_awesome_rounded,
          label: spkOn
              ? sparkle.label(locale)
              : (isEs ? 'Natura & Brillo' : 'Nature & Sparkle'),
          active: spkOn,
          color: const Color(0xFF69F0AE),
          mix: spkMix,
          onToggle: () => _safeCall(controller.toggleAmbientSparkle),
          onMix: (v) => _safeCall(() => controller.setAmbientSparkleMix(v)),
          onCycle: () => _safeCall(controller.cycleAmbientSparkle),
        ),
      ],
    );
  }
}
