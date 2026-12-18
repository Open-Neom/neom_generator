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

/// Reusable rich visual card for any [NeomSoundscapePreset] showing its gently
/// animated Mandala thumbnail, warm sensory badges (Mantra + Instrument + Air),
/// and vibrant aura styling.
class NeomSoundscapePresetCard extends StatelessWidget {
  final NeomSoundscapePreset preset;
  final String locale;
  final VoidCallback? onTap;
  final bool animateThumbnail;

  const NeomSoundscapePresetCard({
    super.key,
    required this.preset,
    required this.locale,
    this.onTap,
    this.animateThumbnail = true,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Color(preset.primaryColorValue);
    final glow = Color(preset.glowColorValue);
    final secondary = Color(preset.secondaryColorValue);

    final sensoryTags = <String>[
      if (preset.mantra != NeomMantraVoice.none)
        '${preset.mantra.glyph} ${preset.mantra.label}',
      if (preset.instrument != NeomInstrumentType.none)
        preset.instrument.label(locale),
      if (preset.atmosphere != NeomAtmosphereType.none)
        preset.atmosphere.label(locale),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap ??
            () => Sint.toNamed(NeomSoundscapeRoutes.player, arguments: preset),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primary.withValues(alpha: 0.34),
                secondary.withValues(alpha: 0.14),
                const Color(0xFF0A0C18).withValues(alpha: 0.94),
              ],
            ),
            border: Border.all(
              color: glow.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.18),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              NeomMandalaThumbnail(
                preset: preset,
                size: 72,
                animate: animateThumbnail,
              ),
              const SizedBox(width: 13),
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
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (preset.isPro) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.65),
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
                    const SizedBox(height: 4),
                    Text(
                      preset.getDescription(locale),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.32,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: sensoryTags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: glow.withValues(alpha: 0.34),
                            ),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              color: glow.withValues(alpha: 0.95),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [glow, primary],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: glow.withValues(alpha: 0.4),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standalone browsable catalog page for Cyberneom's vibrant sensory
/// Mantras & Soundscapes sanctuary.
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
        title: isEs ? 'Mantras & Paisajes Vivos' : 'Living Mantras & Soundscapes',
      ),
      body: WebContentWrapper(
        maxWidth: 960,
        padding: EdgeInsets.zero,
        child: Container(
          decoration: AppTheme.appBoxDecoration,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              // Warm evocative sanctuary hero banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF282068),
                      Color(0xFF15183A),
                      Color(0xFF0A0D20),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF5CE1E6).withValues(alpha: 0.42),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('ॐ', style: TextStyle(fontSize: 20, color: Color(0xFF5CE1E6))),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEs
                                ? 'Sesiones vivas hechas a tu medida'
                                : 'Living sessions shaped to your taste',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isEs
                          ? 'Elige un mandala y sumérgete: cada sesión une canto Omming que respira contigo, gong, cuencos o flauta y paisajes vivos que puedes adaptar en cualquier momento.'
                          : 'Choose a mandala and immerse yourself: each session blends breathing Omming vocals, gong, bowls or flute, and living cosmic visuals you can adapt anytime.',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        height: 1.38,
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
                        label: Text(
                          isEs
                              ? 'Todas (${NeomSoundscapeCatalog.all.length})'
                              : 'All (${NeomSoundscapeCatalog.all.length})',
                        ),
                        selected: _selectedCategory == null,
                        selectedColor:
                            const Color(0xFF5CE1E6).withValues(alpha: 0.24),
                        backgroundColor: Colors.white10,
                        labelStyle: TextStyle(
                          color: _selectedCategory == null
                              ? const Color(0xFF5CE1E6)
                              : Colors.white70,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedCategory = null),
                      ),
                    ),
                    ...NeomSoundscapeCategory.values.map((cat) {
                      final selected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat.label(locale)),
                          selected: selected,
                          selectedColor:
                              const Color(0xFF5CE1E6).withValues(alpha: 0.24),
                          backgroundColor: Colors.white10,
                          labelStyle: TextStyle(
                            color: selected
                                ? const Color(0xFF5CE1E6)
                                : Colors.white70,
                            fontSize: 12,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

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
