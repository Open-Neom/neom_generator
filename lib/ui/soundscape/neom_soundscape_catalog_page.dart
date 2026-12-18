import 'package:flutter/material.dart';
import 'package:neom_commons/app_flavour.dart';
import 'package:neom_commons/ui/theme/app_theme.dart';
import 'package:neom_commons/ui/widgets/web_content_wrapper.dart';
import 'package:sint/sint.dart';

import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../engine/neom_soundscape_engine.dart';
import 'neom_mandala_vortex_painter.dart';

/// Route constant for the real-time hybrid soundscape player & catalog.
class NeomSoundscapeRoutes {
  NeomSoundscapeRoutes._();

  static const String catalog = '/soundscape-catalog';
  static const String player = '/soundscape-player';
}

/// Reusable rich visual card for any [NeomSoundscapePreset] showing its custom
/// live-drawn Mandala thumbnail, Hz/beat tuning, active layers (Omming + Gong /
/// Flute / Bowl + Air), and Free/PRO badge.
class NeomSoundscapePresetCard extends StatelessWidget {
  final NeomSoundscapePreset preset;
  final String locale;
  final VoidCallback? onTap;

  const NeomSoundscapePresetCard({
    super.key,
    required this.preset,
    required this.locale,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Color(preset.primaryColorValue);
    final glow = Color(preset.glowColorValue);
    final secondary = Color(preset.secondaryColorValue);

    final layerTags = <String>[
      '${preset.carrierHz.toStringAsFixed(0)} Hz · Δ ${preset.binauralBeatHz.toStringAsFixed(1)}',
      if (preset.mantra != NeomMantraVoice.none) 'OM ${preset.mantra.label}',
      if (preset.instrument != NeomInstrumentType.none)
        preset.instrument.label(locale).split(' ').first,
      if (preset.atmosphere != NeomAtmosphereType.none)
        preset.atmosphere.label(locale).split(' ').first,
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap ??
            () => Sint.toNamed(NeomSoundscapeRoutes.player, arguments: preset),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primary.withValues(alpha: 0.24),
                const Color(0xFF0D0F1B).withValues(alpha: 0.92),
              ],
            ),
            border: Border.all(
              color: glow.withValues(alpha: 0.36),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              NeomMandalaThumbnail(preset: preset, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preset.getName(locale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (preset.isPro) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.55),
                              ),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      preset.getDescription(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: layerTags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.36),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: secondary.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              color: glow.withValues(alpha: 0.92),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.play_circle_fill_rounded,
                color: glow,
                size: 32,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standalone browsable catalog page for Cyberneom's real-time hybrid
/// audiovisual sessions (Omming + Binaural Drone + Gong / Bowl / Flute + Air).
class NeomSoundscapeCatalogPage extends StatefulWidget {
  const NeomSoundscapeCatalogPage({super.key});

  @override
  State<NeomSoundscapeCatalogPage> createState() =>
      _NeomSoundscapeCatalogPageState();
}

class _NeomSoundscapeCatalogPageState extends State<NeomSoundscapeCatalogPage> {
  NeomSoundscapeCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final items = _selectedCategory == null
        ? NeomSoundscapeCatalog.all
        : NeomSoundscapeCatalog.all
            .where((p) => p.category == _selectedCategory)
            .toList();

    return Scaffold(
      backgroundColor: AppFlavour.getBackgroundColor(),
      appBar: SintAppBar(
        title: isEs ? 'Mantras & Paisajes en Vivo' : 'Live Mantras & Soundscapes',
      ),
      body: WebContentWrapper(
        maxWidth: 960,
        padding: EdgeInsets.zero,
        child: Container(
          decoration: AppTheme.appBoxDecoration,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A1F4B), Color(0xFF101325)],
                  ),
                  border: Border.all(
                    color: const Color(0xFF5CE1E6).withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEs
                          ? 'Motor Híbrido en Tiempo Real · 100% Personalizable'
                          : 'Real-Time Hybrid Engine · 100% Customizable',
                      style: const TextStyle(
                        color: Color(0xFF5CE1E6),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isEs
                          ? 'Combina frecuencia binaural fija de fondo, coro vocal Omming afinado a tu tónica, aire/lluvia y gong, cuencos o flauta bansuri con visuales reactivos.'
                          : 'Combines a steady binaural background drone, pitch-locked vocal Omming choir, atmospheric air/rain, and Gong, Singing Bowls, or Bansuri Flute with live reactive visuals.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Category filter pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(isEs ? 'Todas (${NeomSoundscapeCatalog.all.length})' : 'All (${NeomSoundscapeCatalog.all.length})'),
                        selected: _selectedCategory == null,
                        selectedColor: const Color(0xFF5CE1E6).withValues(alpha: 0.24),
                        backgroundColor: Colors.white10,
                        labelStyle: TextStyle(
                          color: _selectedCategory == null
                              ? const Color(0xFF5CE1E6)
                              : Colors.white70,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _selectedCategory = null),
                      ),
                    ),
                    ...NeomSoundscapeCategory.values.map((cat) {
                      final selected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat.label(locale)),
                          selected: selected,
                          selectedColor: const Color(0xFF5CE1E6).withValues(alpha: 0.24),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected
                                ? const Color(0xFF5CE1E6)
                                : Colors.white70,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Responsive preset cards
              ...items.map((preset) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: NeomSoundscapePresetCard(
                    preset: preset,
                    locale: locale,
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
