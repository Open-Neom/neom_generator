import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:neom_commons/app_flavour.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/ui/theme/app_theme.dart';
import 'package:neom_commons/ui/widgets/web_content_wrapper.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_core/domain/use_cases/neom_audio_visual_signal.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:neom_states/data/state_catalog.dart';
import 'package:neom_states/domain/models/frequency_state.dart';
import 'package:sint/sint.dart';

import '../../data/incienso_catalog.dart';
import '../../data/neom_soundscape_catalog.dart';
import '../../domain/models/incienso.dart';
import '../../domain/models/neom_soundscape_preset.dart';
import '../../utils/constants/generator_translation_constants.dart';
import '../../utils/incienso_icons.dart';
import '../incienso/incienso_detail_sheet.dart';
import '../soundscape/neom_soundscape_catalog_page.dart';
import '../soundscape/neom_soundscape_visual_registry.dart';

enum _ExperienceCategory { visuals, soundscapes, inciensos, states }

/// Grouped, filterable Experiences hub for Cyberneom.
///
/// Replaces the long flat list with 3 clear top categories:
/// 1. **Visuales**: grouped into Geometry & Cymatics, Breath/Motion/Wave, and
///    Spatial VR (mobile-only, hidden on Web where VR routes are unavailable).
/// 2. **Inciensos**: filterable by target state (Calm, Focus, Sleep, etc.) plus
///    Free/PRO selector and Community explorer.
/// 3. **Estados**: responsive grid of guided frequency states (`/x/{id}`).
class NeomExperiencesPage extends StatefulWidget {
  const NeomExperiencesPage({super.key});

  @override
  State<NeomExperiencesPage> createState() => _NeomExperiencesPageState();
}

class _NeomExperiencesPageState extends State<NeomExperiencesPage> {
  _ExperienceCategory _selectedCategory = _ExperienceCategory.visuals;
  NeomSoundscapeCategory? _selectedSoundscapeCategory;
  NeomNeuroState? _selectedInciensoState;
  bool _showProOnly = false;

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final liveSession = _activeAudioSession();

    return Scaffold(
      backgroundColor: AppFlavour.getBackgroundColor(),
      appBar: SintAppBar(
        title: GeneratorTranslationConstants.experiences.tr,
      ),
      body: WebContentWrapper(
        maxWidth: 960,
        padding: EdgeInsets.zero,
        child: Container(
          decoration: AppTheme.appBoxDecoration,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 580 ? 2 : 1;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _buildCategorySelector(isEs),
                  if (liveSession != null && liveSession.isPlaying) ...[
                    const SizedBox(height: 8),
                    _buildLiveAudioPill(liveSession, isEs),
                  ],
                  const SizedBox(height: 12),
                  ...switch (_selectedCategory) {
                    _ExperienceCategory.visuals =>
                      _buildVisualsView(isEs, columns),
                    _ExperienceCategory.soundscapes =>
                      _buildSoundscapesView(locale, isEs, columns),
                    _ExperienceCategory.inciensos =>
                      _buildInciensosView(context, locale, isEs, columns),
                    _ExperienceCategory.states =>
                      _buildStatesView(locale, isEs, columns),
                  },
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  NeomAudioSessionSnapshot? _activeAudioSession() {
    try {
      if (Sint.isRegistered<NeomAudioSessionSignal>()) {
        return Sint.find<NeomAudioSessionSignal>().audioSession;
      }
      if (Sint.isRegistered<NeomAudioVisualSignal>()) {
        final sig = Sint.find<NeomAudioVisualSignal>();
        if (sig is NeomAudioSessionSignal) return sig.audioSession;
      }
    } catch (_) {}
    return null;
  }

  Widget _buildCategorySelector(bool isEs) {
    final visualCount = kIsWeb ? 8 : 10;
    final inciensoCount = InciensoCatalog.free.length + InciensoCatalog.pro.length;
    final stateCount = StateCatalog.free.length;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _categoryTab(
          category: _ExperienceCategory.visuals,
          icon: Icons.auto_awesome,
          label: isEs ? 'Visuales' : 'Visuals',
          count: visualCount,
          color: AppColor.bondiBlue,
        ),
        _categoryTab(
          category: _ExperienceCategory.soundscapes,
          icon: Icons.self_improvement_rounded,
          label: isEs ? 'Mantras' : 'Mantras',
          count: NeomSoundscapeCatalog.all.length,
          color: const Color(0xFF5CE1E6),
        ),
        _categoryTab(
          category: _ExperienceCategory.inciensos,
          icon: Icons.local_fire_department,
          label: 'Incienso',
          count: inciensoCount,
          color: const Color(0xFFFF6D00),
        ),
        _categoryTab(
          category: _ExperienceCategory.states,
          icon: Icons.psychology,
          label: isEs ? 'Estados' : 'States',
          count: stateCount,
          color: Colors.amber,
        ),
      ],
    );
  }

  Widget _categoryTab({
    required _ExperienceCategory category,
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    final selected = _selectedCategory == category;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedCategory = category),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withAlpha(34) : Colors.white.withAlpha(10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.white12,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? color : Colors.white54, size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? color.withAlpha(55) : Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? color : Colors.white54,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveAudioPill(NeomAudioSessionSnapshot session, bool isEs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.bondiBlue.withAlpha(24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.bondiBlue.withAlpha(80)),
      ),
      child: Row(
        children: [
          Icon(Icons.graphic_eq, color: AppColor.bondiBlue, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isEs
                  ? 'Audio activo: ${session.leftHz.toStringAsFixed(0)} Hz · beat ${session.beatHz.toStringAsFixed(1)} Hz — los visuales se sincronizan automáticamente'
                  : 'Live audio: ${session.leftHz.toStringAsFixed(0)} Hz · beat ${session.beatHz.toStringAsFixed(1)} Hz — visuals sync automatically',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════
  // TAB 1: VISUAL EXPERIENCES (GROUPED)
  // ═══════════════════════════════════════════

  List<Widget> _buildVisualsView(bool isEs, int columns) {
    final geometryCards = [
      _visualCard(
        icon: Icons.view_in_ar_rounded,
        title: isEs ? 'Espacio 3D Reactivo' : 'Reactive 3D Space',
        subtitle: isEs
            ? 'Santuario 3D 360° que cambia con tu Hz, Omming y gong'
            : '360° 3D Sanctuary morphing with Hz, Omming & gong',
        tag: '3D · 360°',
        color: const Color(0xFF64FFDA),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.spatial3d},
        ),
      ),
      _visualCard(
        icon: Icons.spa_rounded,
        title: isEs ? 'Mandalas & Omming' : 'Mandalas & Omming',
        subtitle: isEs
            ? 'Mantras vivos, looper de voz, Propiarmonía y exportar WAV'
            : 'Live chants, voice looper, Propiarmonía & WAV export',
        tag: isEs ? 'Vivo · WAV' : 'Live · WAV',
        color: const Color(0xFFFFB74D),
        onTap: () => Sint.toNamed(
          NeomSoundscapeRoutes.player,
          arguments: {'visualMode': NeomAmbientVisualMode.mandala},
        ),
      ),
      _visualCard(
        icon: Icons.auto_awesome,
        title: GeneratorTranslationConstants.fractalVisualization.tr,
        subtitle: isEs
            ? 'Mandelbrot, Julia, Newton, Ship y Multibrot'
            : 'Mandelbrot, Julia, Newton, Ship & Multibrot',
        tag: 'GPU · Zoom',
        color: Colors.purpleAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.fractalFullscreen),
      ),
      _visualCard(
        icon: Icons.grid_on,
        title: GeneratorTranslationConstants.neomatics.tr,
        subtitle: isEs
            ? 'Placas de Chladni reactivas a cada Hz'
            : 'Chladni plates reacting to every Hz',
        tag: isEs ? 'Cimática' : 'Cymatics',
        color: Colors.deepOrange,
        onTap: () => Sint.toNamed(AppRouteConstants.neomaticsFullscreen),
      ),
      _visualCard(
        icon: Icons.blur_circular,
        title: GeneratorTranslationConstants.neuroMandala.tr,
        subtitle: isEs
            ? 'Geometría sagrada por capas y respiración'
            : 'Generative sacred geometry by breath & Hz',
        tag: isEs ? 'Simetría' : 'Symmetry',
        color: const Color(0xFF9575CD),
        onTap: () => Sint.toNamed(AppRouteConstants.neuromandalaFullscreen),
      ),
    ];

    final motionCards = [
      _visualCard(
        icon: Icons.blur_on,
        title: GeneratorTranslationConstants.neuroFlocking.tr,
        subtitle: isEs
            ? 'Enjambre 3D interactivo atraído por tacto y pulso'
            : 'Interactive 3D swarm guided by touch and pulse',
        tag: 'Boids 3D',
        color: Colors.cyanAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.flockingFullscreen),
      ),
      _visualCard(
        icon: Icons.self_improvement,
        title: GeneratorTranslationConstants.neuroBreathing.tr,
        subtitle: isEs
            ? 'Guía interactiva de respiración (4-7-8, cuadrada, calma)'
            : 'Interactive breathing guide (4-7-8, box, calm)',
        tag: isEs ? 'Interactivo' : 'Interactive',
        color: Colors.greenAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.breathingFullscreen),
      ),
      _visualCard(
        icon: Icons.show_chart_rounded,
        title: isEs ? 'Osciloscopio' : 'Oscilloscope',
        subtitle: isEs
            ? 'Forma de onda en tiempo real de la Cámara Neom'
            : 'Real-time waveform monitor from Cámara Neom',
        tag: 'PCM · Live',
        color: AppColor.bondiBlue,
        onTap: () => Sint.toNamed(AppRouteConstants.oscilloscopeFullscreen),
      ),
    ];

    final vrCards = [
      _visualCard(
        icon: Icons.threed_rotation,
        title: GeneratorTranslationConstants.neuroVR360.tr,
        subtitle: isEs
            ? 'Entorno esférico 360° con giroscopio y audio espacial'
            : '360° spherical field with gyroscope and spatial audio',
        tag: 'VR 360°',
        color: Colors.orangeAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.spatial360Fullscreen),
      ),
      _visualCard(
        icon: Icons.view_in_ar,
        title: GeneratorTranslationConstants.neuroVR360Stereo.tr,
        subtitle: isEs
            ? 'Modo estereoscópico dividido para visores Cardboard / VR'
            : 'Split stereoscopic mode for VR headsets',
        tag: 'Estéreo VR',
        color: Colors.deepOrangeAccent,
        onTap: () => Sint.toNamed(AppRouteConstants.vr360StereoFullscreen),
      ),
    ];

    return [
      _groupHeader(
        icon: Icons.waves_rounded,
        title: isEs ? 'Respiración, Movimiento & Onda' : 'Breath, Motion & Wave',
        subtitle: isEs
            ? 'Visualizaciones táctiles de ritmo, respiración y audio'
            : 'Tactile breath, swarm, and waveform visualizers',
        color: Colors.cyanAccent,
      ),
      const SizedBox(height: 10),
      ..._responsiveRows(motionCards, columns),
      const SizedBox(height: 18),
      _groupHeader(
        icon: Icons.blur_circular,
        title: isEs ? 'Geometría & Cymática' : 'Geometry & Cymatics',
        subtitle: isEs
            ? 'Patrones matemáticos que cambian con tu frecuencia'
            : 'Mathematical patterns driven by frequency',
        color: Colors.purpleAccent,
      ),
      const SizedBox(height: 10),
      ..._responsiveRows(geometryCards, columns),
      if (!kIsWeb) ...[
        const SizedBox(height: 18),
        _groupHeader(
          icon: Icons.view_in_ar,
          title: isEs ? 'Inmersión Espacial (VR)' : 'Spatial VR Immersion',
          subtitle: isEs
              ? 'Experiencias 360° y estereoscópicas para móvil y visor'
              : '360° and stereoscopic views for mobile & headsets',
          color: Colors.orangeAccent,
        ),
        const SizedBox(height: 10),
        ..._responsiveRows(vrCards, columns),
      ],
    ];
  }

  // ═══════════════════════════════════════════
  // TAB 2: HYBRID MANTRAS & SOUNDSCAPES
  // ═══════════════════════════════════════════

  List<Widget> _buildSoundscapesView(
    String locale,
    bool isEs,
    int columns,
  ) {
    final presets = _selectedSoundscapeCategory == null
        ? NeomSoundscapeCatalog.all
        : NeomSoundscapeCatalog.all
            .where((p) => p.category == _selectedSoundscapeCategory)
            .toList();

    final cards = presets
        .map(
          (preset) => NeomSoundscapePresetCard(
            preset: preset,
            locale: locale,
          ),
        )
        .toList();

    return [
      _groupHeader(
        icon: Icons.graphic_eq_rounded,
        title: isEs
            ? 'Sesiones Híbridas en Tiempo Real'
            : 'Real-Time Hybrid Soundscapes',
        subtitle: isEs
            ? 'Frecuencia binaural de fondo + Omming afinado + Aire + Gong, Cuenco o Flauta'
            : 'Steady binaural carrier + Pitch-locked Omming + Air + Gong, Bowl or Flute',
        color: const Color(0xFF5CE1E6),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(isEs ? 'Todas' : 'All'),
                selected: _selectedSoundscapeCategory == null,
                selectedColor: const Color(0xFF5CE1E6).withAlpha(55),
                backgroundColor: Colors.white.withAlpha(10),
                labelStyle: TextStyle(
                  color: _selectedSoundscapeCategory == null
                      ? const Color(0xFF5CE1E6)
                      : Colors.white70,
                  fontSize: 11.5,
                ),
                onSelected: (_) =>
                    setState(() => _selectedSoundscapeCategory = null),
              ),
            ),
            ...NeomSoundscapeCategory.values.map((cat) {
              final selected = _selectedSoundscapeCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat.label(locale)),
                  selected: selected,
                  selectedColor: const Color(0xFF5CE1E6).withAlpha(55),
                  backgroundColor: Colors.white.withAlpha(10),
                  labelStyle: TextStyle(
                    color: selected
                        ? const Color(0xFF5CE1E6)
                        : Colors.white70,
                    fontSize: 11.5,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedSoundscapeCategory = cat),
                ),
              );
            }),
          ],
        ),
      ),
      const SizedBox(height: 12),
      ..._responsiveRows(cards, columns),
    ];
  }

  // ═══════════════════════════════════════════
  // TAB 3: INCIENSOS (FILTERABLE BY GOAL)
  // ═══════════════════════════════════════════

  List<Widget> _buildInciensosView(
    BuildContext context,
    String locale,
    bool isEs,
    int columns,
  ) {
    final allInciensos = [...InciensoCatalog.free, ...InciensoCatalog.pro];
    final filtered = allInciensos.where((i) {
      if (_showProOnly && !i.isPro) return false;
      if (_selectedInciensoState != null &&
          i.targetState != _selectedInciensoState) {
        return false;
      }
      return true;
    }).toList();

    return [
      // Explore Community banner
      Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Sint.toNamed('/incienso-explore'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6D00).withAlpha(22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFF6D00).withAlpha(85),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.explore_rounded,
                  color: Color(0xFFFF6D00),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEs ? 'EXPLORAR COMUNIDAD' : 'EXPLORE COMMUNITY',
                        style: const TextStyle(
                          color: Color(0xFFFF6D00),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        isEs
                            ? 'Sesiones grabadas y compartidas por otros usuarios'
                            : 'Sessions recorded and shared by other users',
                        style: TextStyle(
                          color: const Color(0xFFFF6D00).withAlpha(185),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Color(0xFFFF6D00),
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),

      // Goal filter chips (Wrap — zero horizontal nested scrolling)
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _filterChip(
            label: isEs ? 'Todos' : 'All',
            selected: _selectedInciensoState == null && !_showProOnly,
            color: const Color(0xFFFF6D00),
            onTap: () => setState(() {
              _selectedInciensoState = null;
              _showProOnly = false;
            }),
          ),
          ...NeomNeuroState.values.map((state) {
            final color = _stateColor(state);
            return _filterChip(
              label: _stateLabel(state, isEs),
              selected: _selectedInciensoState == state,
              color: color,
              onTap: () => setState(() {
                _selectedInciensoState =
                    _selectedInciensoState == state ? null : state;
              }),
            );
          }),
          if (InciensoCatalog.pro.isNotEmpty)
            _filterChip(
              label: 'PRO',
              selected: _showProOnly,
              color: Colors.amber,
              onTap: () => setState(() => _showProOnly = !_showProOnly),
            ),
        ],
      ),
      const SizedBox(height: 14),

      if (filtered.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: Text(
              isEs
                  ? 'No hay protocolos con este filtro'
                  : 'No protocols match this filter',
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
        )
      else
        ..._responsiveRows(
          filtered.map((i) => _inciensoCard(context, i, locale)).toList(),
          columns,
        ),
    ];
  }

  // ═══════════════════════════════════════════
  // TAB 3: ESTADOS
  // ═══════════════════════════════════════════

  List<Widget> _buildStatesView(String locale, bool isEs, int columns) {
    return [
      _groupHeader(
        icon: Icons.psychology,
        title: GeneratorTranslationConstants.states.tr,
        subtitle: GeneratorTranslationConstants.statesSubtitle.tr,
        color: Colors.amber,
      ),
      const SizedBox(height: 12),
      ..._responsiveRows(
        StateCatalog.free.map((s) => _stateCard(s, locale)).toList(),
        columns,
      ),
    ];
  }

  // ═══════════════════════════════════════════
  // SHARED LAYOUT & CARD HELPERS
  // ═══════════════════════════════════════════

  /// Height-adaptive rows emitted directly as [ListView] children so SliverList
  /// virtualizes smoothly and high text scaling (2.0x) never overflows.
  List<Widget> _responsiveRows(List<Widget> cards, int columns) {
    if (columns <= 1) {
      return [
        for (var i = 0; i < cards.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i < cards.length - 1 ? 8 : 0),
            child: cards[i],
          ),
      ];
    }
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += columns) {
      final rowItems = <Widget>[];
      for (var c = 0; c < columns; c++) {
        if (i + c < cards.length) {
          rowItems.add(Expanded(child: cards[i + c]));
        } else {
          rowItems.add(const Expanded(child: SizedBox.shrink()));
        }
        if (c < columns - 1) rowItems.add(const SizedBox(width: 10));
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + columns < cards.length ? 10 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rowItems,
          ),
        ),
      );
    }
    return rows;
  }

  Widget _groupHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withAlpha(24),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withAlpha(42) : Colors.white.withAlpha(10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : Colors.white12,
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : Colors.white70,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _visualCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String tag,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: color.withAlpha(14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withAlpha(55)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$tag · $subtitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: color.withAlpha(130),
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stateCard(FrequencyState state, String locale) {
    final name = state.names[locale] ?? state.names['es'] ?? state.id;
    final beatHz = (state.rightFrequency - state.leftFrequency).abs();
    final minutes = state.duration.inMinutes;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Sint.toNamed('/x/${state.id}'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: state.screenColor.withAlpha(14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: state.screenColor.withAlpha(50)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: state.screenColor.withAlpha(28),
                  shape: BoxShape.circle,
                ),
                child: Icon(state.icon, color: state.screenColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: state.screenColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${beatHz.toStringAsFixed(0)} Hz · $minutes min',
                      style: TextStyle(
                        color: state.screenColor.withAlpha(155),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.play_circle_outline,
                color: state.screenColor.withAlpha(140),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inciensoCard(BuildContext context, Incienso incienso, String locale) {
    final name = incienso.getName(locale);
    final beat = incienso.binauralBeatHz;
    final minutes = incienso.suggestedDuration.inMinutes;
    final color = _stateColor(incienso.targetState);
    final description = incienso.getDescription(locale);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => InciensoDetailSheet.show(context, incienso, () {
          Sint.toNamed(AppRouteConstants.generator, arguments: [incienso]);
        }),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withAlpha(12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withAlpha(48)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  InciensoIcons.resolve(incienso.iconCodePoint),
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: TextStyle(
                              color: color,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (incienso.isPro) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withAlpha(32),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${beat.toStringAsFixed(1)} Hz · $minutes min',
                      style: TextStyle(
                        color: color.withAlpha(145),
                        fontSize: 11,
                        fontFamily: 'Courier',
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          color: Colors.white.withAlpha(140),
                          fontSize: 11,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.info_outline, color: color.withAlpha(90), size: 17),
            ],
          ),
        ),
      ),
    );
  }

  String _stateLabel(NeomNeuroState state, bool isEs) {
    return switch (state) {
      NeomNeuroState.sleep => isEs ? 'Sueño' : 'Sleep',
      NeomNeuroState.calm => isEs ? 'Calma' : 'Calm',
      NeomNeuroState.neutral => isEs ? 'Neutro' : 'Neutral',
      NeomNeuroState.creativity => isEs ? 'Creatividad' : 'Creativity',
      NeomNeuroState.focus => isEs ? 'Enfoque' : 'Focus',
      NeomNeuroState.integration => isEs ? 'Integración' : 'Integration',
    };
  }

  Color _stateColor(NeomNeuroState state) {
    switch (state) {
      case NeomNeuroState.sleep:
        return const Color(0xFF6C63FF);
      case NeomNeuroState.calm:
        return const Color(0xFF4FC3F7);
      case NeomNeuroState.neutral:
        return AppColor.bondiBlue;
      case NeomNeuroState.creativity:
        return const Color(0xFFAB47BC);
      case NeomNeuroState.focus:
        return const Color(0xFF66BB6A);
      case NeomNeuroState.integration:
        return const Color(0xFFFFB74D);
    }
  }
}
