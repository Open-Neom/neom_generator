import 'dart:async';

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_core/domain/model/neom/neom_neuro_state.dart';
import 'package:neom_states/data/state_catalog.dart';
import 'package:neom_states/domain/models/frequency_state.dart';
import 'package:sint/sint.dart';

import '../../data/firestore/incienso_firestore.dart';
import '../../data/incienso_catalog.dart';
import '../../domain/models/incienso.dart';
import '../../utils/incienso_icons.dart';
import '../neom_generator_controller.dart';

/// Compact 2-button dock mounted inside Cámara Neom's left sidebar (Web) and
/// quick bar (Mobile) so every user can open the public **Inciensos** and
/// **Estados** catalogs in a spacious modal without needing Lab access.
class ChamberCatalogLauncherDock extends StatelessWidget {
  final NeomGeneratorController controller;
  final bool compact;

  const ChamberCatalogLauncherDock({
    super.key,
    required this.controller,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    return Container(
      key: const ValueKey('chamber-catalog-launcher-dock'),
      padding: EdgeInsets.all(compact ? 6 : 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_mosaic_outlined,
                  size: 12,
                  color: Colors.white54,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    (isEs ? 'CATÁLOGOS PÚBLICOS' : 'PUBLIC CATALOGS'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _CatalogTriggerPill(
                  key: const ValueKey('chamber-open-inciensos-catalog'),
                  icon: Icons.local_fire_department_rounded,
                  label: isEs ? 'Inciensos' : 'Inciensos',
                  accent: const Color(0xFFF59E0B),
                  onTap: () => ChamberCatalogModal.show(
                    context,
                    controller: controller,
                    initialTab: 0,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CatalogTriggerPill(
                  key: const ValueKey('chamber-open-states-catalog'),
                  icon: Icons.psychology_alt_rounded,
                  label: isEs ? 'Estados' : 'States',
                  accent: const Color(0xFFA78BFA),
                  onTap: () => ChamberCatalogModal.show(
                    context,
                    controller: controller,
                    initialTab: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogTriggerPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _CatalogTriggerPill({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: 0.22),
                accent.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: accent.withValues(alpha: 0.48)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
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
}

/// Large public catalog modal for browsing and immediately launching **Inciensos**
/// (curated + community presets) and **Estados** (`StateCatalog`) right inside
/// Cámara Neom without leaving the meditation chamber.
class ChamberCatalogModal extends StatefulWidget {
  final NeomGeneratorController controller;
  final int initialTab;

  const ChamberCatalogModal({
    super.key,
    required this.controller,
    this.initialTab = 0,
  });

  static Future<void> show(
    BuildContext context, {
    required NeomGeneratorController controller,
    int initialTab = 0,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => ChamberCatalogModal(
        controller: controller,
        initialTab: initialTab,
      ),
    );
  }

  /// Converts a [FrequencyState] from `neom_states` into a playable [Incienso]
  /// so it runs natively inside Cámara Neom with full audio, visuals & timer.
  static Incienso inciensoFromState(FrequencyState state) {
    final mappedPhases = <InciensoPhase>[];
    for (int i = 0; i < state.phases.length; i++) {
      final p = state.phases[i];
      final nextStart = i + 1 < state.phases.length
          ? state.phases[i + 1].startAt
          : state.duration;
      final phaseDur = nextStart > p.startAt
          ? nextStart - p.startAt
          : const Duration(minutes: 3);
      final beat = (p.rightFrequency - p.leftFrequency).abs();
      mappedPhases.add(
        InciensoPhase(
          startBeatHz: beat,
          endBeatHz: beat,
          duration: phaseDur,
          startAt: p.startAt,
        ),
      );
    }

    return Incienso(
      id: 'state-${state.id}',
      stateId: state.id,
      names: state.names,
      descriptions: state.descriptions,
      leftFrequencyHz: state.leftFrequency,
      rightFrequencyHz: state.rightFrequency,
      suggestedDuration: state.duration,
      phases: mappedPhases,
      screenColorValue: state.screenColor.toARGB32(),
      pulseFrequencyHz: state.pulseFrequency,
      isPro: state.isPro,
      tags: ['state', state.id],
    );
  }

  @override
  State<ChamberCatalogModal> createState() => _ChamberCatalogModalState();
}

class _ChamberCatalogModalState extends State<ChamberCatalogModal> {
  late int _tabIndex;
  String _searchQuery = '';
  String _inciensoFilter = 'all';
  List<Incienso> _communityInciensos = const [];
  bool _loadingCommunity = false;

  static const _inciensoFilters = <String, ({String es, String en})>{
    'all': (es: 'Todos', en: 'All'),
    'sleep': (es: 'Sueño', en: 'Sleep'),
    'focus': (es: 'Enfoque', en: 'Focus'),
    'calm': (es: 'Calma', en: 'Calm'),
    'creativity': (es: 'Creatividad', en: 'Creativity'),
    'integration': (es: 'Integración', en: 'Integration'),
    'community': (es: 'Comunidad', en: 'Community'),
  };

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 1);
    unawaited(_loadCommunityInciensos());
  }

  Future<void> _loadCommunityInciensos() async {
    if (mounted) setState(() => _loadingCommunity = true);
    try {
      final fetched = await InciensoFirestore().fetchPublic(limit: 30);
      if (mounted) {
        setState(() {
          _communityInciensos = fetched;
          _loadingCommunity = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCommunity = false);
    }
  }

  List<Incienso> _filteredInciensos(String locale) {
    final source = _inciensoFilter == 'community'
        ? _communityInciensos
        : InciensoCatalog.all;
    final query = _searchQuery.trim().toLowerCase();

    return source.where((inc) {
      if (_inciensoFilter != 'all' && _inciensoFilter != 'community') {
        final stateMatch = inc.targetState.name.toLowerCase() == _inciensoFilter;
        final tagMatch = inc.tags.any((t) => t.toLowerCase() == _inciensoFilter);
        if (!stateMatch && !tagMatch) return false;
      }
      if (query.isNotEmpty) {
        final name = inc.getName(locale).toLowerCase();
        final desc = inc.getDescription(locale).toLowerCase();
        if (!name.contains(query) && !desc.contains(query)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  List<FrequencyState> _filteredStates(String locale) {
    final query = _searchQuery.trim().toLowerCase();
    return StateCatalog.all.where((st) {
      if (query.isEmpty) return true;
      return st.name(locale).toLowerCase().contains(query) ||
          st.description(locale).toLowerCase().contains(query);
    }).toList(growable: false);
  }

  Future<void> _launchIncienso(Incienso incienso) async {
    Navigator.of(context).pop();
    await widget.controller.loadIncienso(incienso, autoStart: true);
  }

  Future<void> _launchState(FrequencyState state) async {
    final mapped = ChamberCatalogModal.inciensoFromState(state);
    Navigator.of(context).pop();
    await widget.controller.loadIncienso(mapped, autoStart: true);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';
    final mediaSize = MediaQuery.sizeOf(context);
    final dialogWidth = (mediaSize.width * 0.90).clamp(320.0, 920.0);
    final dialogHeight = (mediaSize.height * 0.84).clamp(420.0, 760.0);
    final activeId = widget.controller.activeIncienso?.id;

    return Dialog(
      key: const ValueKey('chamber-catalog-modal'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF101528), Color(0xFF070B14)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: (_tabIndex == 0
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFA78BFA))
                .withValues(alpha: 0.38),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.65),
              blurRadius: 34,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Modal Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
              child: Row(
                children: [
                  Icon(
                    _tabIndex == 0
                        ? Icons.local_fire_department_rounded
                        : Icons.psychology_alt_rounded,
                    color: _tabIndex == 0
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFFA78BFA),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEs
                              ? 'Catálogo de Inciensos & Estados'
                              : 'Inciensos & States Catalog',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          isEs
                              ? 'Elige un protocolo o estado neuroarmónico para iniciarlo directo en Cámara Neom'
                              : 'Pick any protocol or neuroharmonic state to launch right inside Neom Chamber',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isEs ? 'Cerrar' : 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),

            // ── Tab Switcher + Search ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 560;
                  final switcher = Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _modalTabButton(
                          key: const ValueKey('catalog-modal-tab-inciensos'),
                          selected: _tabIndex == 0,
                          accent: const Color(0xFFF59E0B),
                          icon: Icons.local_fire_department_rounded,
                          label: 'Inciensos (${InciensoCatalog.all.length})',
                          onTap: () => setState(() => _tabIndex = 0),
                        ),
                        const SizedBox(width: 4),
                        _modalTabButton(
                          key: const ValueKey('catalog-modal-tab-states'),
                          selected: _tabIndex == 1,
                          accent: const Color(0xFFA78BFA),
                          icon: Icons.psychology_alt_rounded,
                          label:
                              '${isEs ? 'Estados' : 'States'} (${StateCatalog.all.length})',
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                      ],
                    ),
                  );
                  final searchField = SizedBox(
                    height: 38,
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: isEs
                            ? 'Buscar frecuencia, propósito...'
                            : 'Search frequency, intent...',
                        hintStyle: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 16,
                          color: Colors.white38,
                        ),
                        filled: true,
                        fillColor: Colors.black.withValues(alpha: 0.35),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Colors.white12),
                        ),
                      ),
                    ),
                  );
                  if (wide) {
                    return Row(
                      children: [
                        switcher,
                        const SizedBox(width: 12),
                        Expanded(child: searchField),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      switcher,
                      const SizedBox(height: 8),
                      searchField,
                    ],
                  );
                },
              ),
            ),

            // ── Filter Chips (Inciensos tab) ──
            if (_tabIndex == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
                child: SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _inciensoFilters.entries.map((entry) {
                      final selected = _inciensoFilter == entry.key;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(
                            isEs ? entry.value.es : entry.value.en,
                            style: TextStyle(
                              color: selected ? Colors.white : Colors.white70,
                              fontSize: 11,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Colors.white.withValues(alpha: 0.05),
                          selectedColor:
                              const Color(0xFFF59E0B).withValues(alpha: 0.28),
                          side: BorderSide(
                            color: selected
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.8)
                                : Colors.white12,
                          ),
                          onSelected: (_) =>
                              setState(() => _inciensoFilter = entry.key),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

            const SizedBox(height: 10),
            const Divider(color: Colors.white10, height: 1),

            // ── Main Scrollable Grid ──
            Expanded(
              child: _tabIndex == 0
                  ? _buildInciensosGrid(locale, isEs, activeId)
                  : _buildStatesGrid(locale, isEs, activeId),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modalTabButton({
    required Key key,
    required bool selected,
    required Color accent,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.24) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.72) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: selected ? accent : Colors.white54),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white60,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInciensosGrid(String locale, bool isEs, String? activeId) {
    if (_inciensoFilter == 'community' && _loadingCommunity) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = _filteredInciensos(locale);
    if (items.isEmpty) {
      return Center(
        child: Text(
          isEs
              ? 'No se encontraron inciensos con ese filtro.'
              : 'No inciensos matched this filter.',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 740
            ? 3
            : constraints.maxWidth >= 460
                ? 2
                : 1;
        return GridView.builder(
          key: const ValueKey('catalog-modal-inciensos-grid'),
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: cols == 1 ? 2.6 : 1.55,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final inc = items[index];
            final accent = _colorForState(inc.targetState);
            final isActive = activeId == inc.id;
            final minutes = inc.suggestedDuration.inMinutes;
            return Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _launchIncienso(inc),
                child: Ink(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: isActive ? 0.24 : 0.12),
                        const Color(0xFF0E1322),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive
                          ? accent
                          : accent.withValues(alpha: 0.30),
                      width: isActive ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            InciensoIcons.resolve(inc.iconCodePoint),
                            color: accent,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              inc.getName(locale),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isActive)
                            const Icon(
                              Icons.play_circle_filled_rounded,
                              size: 16,
                              color: Color(0xFF00E676),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Expanded(
                        child: Text(
                          inc.getDescription(locale),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11.5,
                            height: 1.32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _metricTag(
                            '${inc.leftFrequencyHz.toStringAsFixed(0)} Hz · Δ${inc.binauralBeatHz.toStringAsFixed(1)} Hz',
                            accent,
                          ),
                          const Spacer(),
                          Text(
                            '${minutes}m',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatesGrid(String locale, bool isEs, String? activeId) {
    final states = _filteredStates(locale);
    if (states.isEmpty) {
      return Center(
        child: Text(
          isEs
              ? 'No se encontraron estados con ese filtro.'
              : 'No states matched this filter.',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 740
            ? 3
            : constraints.maxWidth >= 460
                ? 2
                : 1;
        return GridView.builder(
          key: const ValueKey('catalog-modal-states-grid'),
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: cols == 1 ? 2.6 : 1.55,
          ),
          itemCount: states.length,
          itemBuilder: (context, index) {
            final st = states[index];
            final accent = Color.lerp(st.screenColor, const Color(0xFFA78BFA), 0.55) ??
                const Color(0xFFA78BFA);
            final isActive = activeId == 'state-${st.id}';
            return Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _launchState(st),
                child: Ink(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        st.screenColor.withValues(alpha: 0.65),
                        const Color(0xFF0E1322),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive ? accent : accent.withValues(alpha: 0.35),
                      width: isActive ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(st.icon, color: accent, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              st.name(locale),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (st.isMultiPhase)
                            _metricTag(
                              '${st.phases.length} ${isEs ? 'fases' : 'phases'}',
                              const Color(0xFF38BDF8),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Expanded(
                        child: Text(
                          st.description(locale),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            height: 1.32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _metricTag(
                            '${st.leftFrequency.toStringAsFixed(0)} Hz · Δ${st.binauralBeat.toStringAsFixed(1)} Hz',
                            accent,
                          ),
                          const Spacer(),
                          Text(
                            '${st.duration.inMinutes}m',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _metricTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Color _colorForState(NeomNeuroState state) => switch (state) {
        NeomNeuroState.sleep => const Color(0xFF818CF8),
        NeomNeuroState.calm => const Color(0xFF38BDF8),
        NeomNeuroState.neutral => AppColor.bondiBlue,
        NeomNeuroState.creativity => const Color(0xFFC084FC),
        NeomNeuroState.focus => const Color(0xFF34D399),
        NeomNeuroState.integration => const Color(0xFFF59E0B),
      };
}
