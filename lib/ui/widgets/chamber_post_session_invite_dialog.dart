import 'dart:async';

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/ui/widgets/neom_session_post_card.dart';
import 'package:neom_commons/utils/auth_guard.dart';
import 'package:neom_core/data/firestore/post_firestore.dart';
import 'package:neom_core/data/firestore/profile_firestore.dart';
import 'package:neom_core/domain/model/neom/neom_session_post_data.dart';
import 'package:neom_core/domain/model/post.dart';
import 'package:neom_core/domain/use_cases/timeline_service.dart';
import 'package:neom_core/domain/use_cases/user_service.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:neom_core/utils/enums/post_type.dart';
import 'package:neom_core/utils/neom_error_logger.dart';
import 'package:sint/sint.dart';

import '../../utils/constants/neom_generator_constants.dart';
import '../../utils/musical_note_helper.dart';
import '../neom_generator_controller.dart';
import 'chamber_center_portal.dart';

/// Post-session "Compartir tu sesión" composer shown after completing a
/// Cámara Neom practice (`>= 10s`), allowing the practitioner to capture a
/// quick feeling + reflection note and publish an exclusive, verified
/// `PostType.neomSession` achievement card directly to Cyberneom's Timeline.
class ChamberPostSessionInviteDialog extends StatefulWidget {
  final NeomSessionPostData initialData;
  final Future<bool> Function(NeomSessionPostData data)? onPublish;

  const ChamberPostSessionInviteDialog({
    super.key,
    required this.initialData,
    this.onPublish,
  });

  /// Builds a rich, verified [NeomSessionPostData] snapshot from [controller].
  /// Safe for lightweight test fakes implementing `noSuchMethod`.
  static NeomSessionPostData buildSessionData(
    NeomGeneratorController controller, {
    required Duration elapsed,
  }) {
    final locale = Sint.locale?.languageCode ?? 'es';
    final isEs = locale == 'es';

    double hz = NeomGeneratorConstants.defaultFrequency;
    double beat = 0.0;
    try {
      hz = controller.effectiveFrequency;
      beat = controller.currentBeat.value;
    } catch (_) {}

    final noteMatch = MusicalNoteHelper.fromFrequency(hz);
    final musicalNote = noteMatch?.bilingualLabel ?? '';

    String neuroState = 'neutral';
    try {
      neuroState = controller.neuroState.value.name;
    } catch (_) {}

    int coherencePercent = 0;
    try {
      coherencePercent =
          (controller.painterEngine.hemisphericCoherence * 100)
              .round()
              .clamp(0, 100);
    } catch (_) {}

    int omCount = 0;
    int ommingSeconds = 0;
    int ommingPercent = 0;
    int vocalHarmonyPercent = 0;
    try {
      final snap = controller.propiarmoniaSnapshot.value;
      if (snap.hasOmmingActivity) {
        omCount = snap.ommingPhraseCount;
        ommingSeconds = snap.totalOmmingSeconds.round();
        ommingPercent = snap.ommingPercent.clamp(0, 100);
        vocalHarmonyPercent =
            (snap.harmonicResonance * 100).round().clamp(0, 100);
      }
    } catch (_) {}

    int breathCycles = 0;
    int inciensoCount = 0;
    try {
      breathCycles = controller.inciensoTracker.totalCycles;
      inciensoCount = controller.inciensoCount;
    } catch (_) {}

    final visualMode = readCenterVisualMode(controller);
    final customSymbol = readUseCustomCenterSymbol(controller);
    final preset = readCenterPortalPreset(controller);
    final symbolGlyph = customSymbol ? preset.centerGlyph : 'ॐ';
    final visualScene = visualMode != null
        ? visualMode.label(locale)
        : (isEs ? 'ॐ Cibernético' : 'ॐ Cybernetic');
    final primaryColorValue = (visualMode != null || customSymbol)
        ? preset.primaryColorValue
        : AppColor.bondiBlue.toARGB32();
    final glowColorValue = (visualMode != null || customSymbol)
        ? preset.glowColorValue
        : 0xFF64FFDA;

    final soundLayers = <String>[];
    final soundLayerKeys = <String>[];
    void tryAddLayer(
      bool Function() check,
      String Function() label,
      String Function() keyToken,
    ) {
      try {
        if (check()) {
          soundLayers.add(label());
          soundLayerKeys.add(keyToken());
        }
      } catch (_) {}
    }

    tryAddLayer(
      () => controller.ambientOmmingEnabled.value,
      () =>
          '${controller.ambientMantra.value.glyph} ${controller.ambientMantra.value.label}',
      () => 'om:${controller.ambientMantra.value.name}',
    );
    tryAddLayer(
      () => controller.ambientAirEnabled.value,
      () => controller.ambientAtmosphere.value.label(locale),
      () => 'air:${controller.ambientAtmosphere.value.name}',
    );
    tryAddLayer(
      () => controller.ambientInstrumentEnabled.value,
      () => controller.ambientInstrument.value.label(locale),
      () => 'inst:${controller.ambientInstrument.value.name}',
    );
    tryAddLayer(
      () => controller.ambientHarmonicEnabled.value,
      () => controller.ambientHarmonic.value.label(locale),
      () => 'harm:${controller.ambientHarmonic.value.name}',
    );
    tryAddLayer(
      () => controller.ambientPulseEnabled.value,
      () => controller.ambientPulse.value.label(locale),
      () => 'pulse:${controller.ambientPulse.value.name}',
    );
    tryAddLayer(
      () => controller.ambientSparkleEnabled.value,
      () => controller.ambientSparkle.value.label(locale),
      () => 'sparkle:${controller.ambientSparkle.value.name}',
    );

    bool autoJourney = false;
    try {
      autoJourney = controller.autoJourneyEnabled.value;
    } catch (_) {}

    double detectedBreathRpm = 0.0;
    int detectedBreathCount = 0;
    String breathSensorSource = '';
    try {
      detectedBreathRpm = controller.activeBreathRpm;
      detectedBreathCount = controller.activeBreathCount;
      breathSensorSource = controller.activeBreathSensorSource;
    } catch (_) {}

    final durationSec = elapsed.inSeconds.clamp(1, 86400);
    final achievements = NeomSessionPostData.computeAchievements(
      durationSeconds: durationSec,
      frequencyHz: hz,
      beatHz: beat,
      coherencePercent: coherencePercent,
      omCount: omCount,
      ommingSeconds: ommingSeconds,
      vocalHarmonyPercent: vocalHarmonyPercent,
      breathCycles: breathCycles,
      soundLayers: soundLayers,
      detectedBreathRpm: detectedBreathRpm,
      detectedBreathCount: detectedBreathCount,
    );

    return NeomSessionPostData(
      durationSeconds: durationSec,
      frequencyHz: hz,
      beatHz: beat,
      musicalNote: musicalNote,
      neuroState: neuroState,
      coherencePercent: coherencePercent,
      omCount: omCount,
      ommingSeconds: ommingSeconds,
      ommingPercent: ommingPercent,
      vocalHarmonyPercent: vocalHarmonyPercent,
      breathCycles: breathCycles,
      inciensoCount: inciensoCount,
      symbolGlyph: symbolGlyph,
      visualScene: visualScene,
      primaryColorValue: primaryColorValue,
      glowColorValue: glowColorValue,
      soundLayers: soundLayers,
      achievements: achievements,
      visualModeKey: visualMode?.name ?? 'cybernetic',
      symbolPresetId: preset.id,
      useCustomSymbol: customSymbol,
      soundLayerKeys: soundLayerKeys,
      autoJourney: autoJourney,
      detectedBreathRpm: detectedBreathRpm,
      detectedBreathCount: detectedBreathCount,
      breathSensorSource: breathSensorSource,
    );
  }

  /// Shows the composer only when the user completed a meaningful session
  /// (`elapsed >= minDuration`). Safe for lightweight test fakes.
  static Future<void> showIfEligible(
    BuildContext context,
    NeomGeneratorController controller, {
    required Duration elapsed,
    Duration minDuration = const Duration(seconds: 10),
    Future<bool> Function(NeomSessionPostData data)? onPublish,
  }) async {
    if (!context.mounted || elapsed < minDuration) return;
    final data = buildSessionData(controller, elapsed: elapsed);
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ChamberPostSessionInviteDialog(
        initialData: data,
        onPublish: onPublish,
      ),
    );
  }

  @override
  State<ChamberPostSessionInviteDialog> createState() =>
      _ChamberPostSessionInviteDialogState();
}

class _ChamberPostSessionInviteDialogState
    extends State<ChamberPostSessionInviteDialog> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedFeeling = '';
  bool _publishing = false;
  String? _errorText;

  static const _esFeelings = [
    '✨ En paz',
    '🎯 Enfocado',
    '🌌 Expansivo',
    '🌙 Descansado',
    '🔥 Inspirado',
  ];

  static const _enFeelings = [
    '✨ Peaceful',
    '🎯 Focused',
    '🌌 Expansive',
    '🌙 Rested',
    '🔥 Inspired',
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  NeomSessionPostData get _currentData => widget.initialData.copyWith(
    note: _noteController.text.trim(),
    feelingAfter: _selectedFeeling,
  );

  Future<bool> _defaultPublishToTimeline(NeomSessionPostData data) async {
    if (!Sint.isRegistered<UserService>()) return false;
    final userService = Sint.find<UserService>();
    final profile = userService.profile;
    if (profile.id.isEmpty) return false;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final tags = <String>{
      'cyberneom',
      'camaraneom',
      '${data.frequencyHz.round()}hz',
      if (data.hasOmming) 'propiarmonia',
      if (data.hasOmming) 'omming',
    }.toList(growable: false);

    final post = Post(
      ownerId: profile.id,
      profileName: profile.name,
      profileImgUrl: profile.photoUrl,
      caption: data.toJsonString(),
      type: PostType.neomSession,
      hashtags: tags,
      isCommentEnabled: true,
      createdTime: nowMs,
      modifiedTime: nowMs,
      lastInteraction: nowMs,
      verificationLevel: profile.verificationLevel,
      slug: 'sesion-${data.frequencyHz.round()}hz-$nowMs',
    );

    final postId = await PostFirestore().insert(post);
    if (postId.isEmpty) return false;
    post.id = postId;

    try {
      if (await ProfileFirestore().addPost(post.ownerId, post.id)) {
        userService.addPostToProfile(post.id);
      }
    } catch (_) {}

    if (Sint.isRegistered<TimelineService>()) {
      final timeline = Sint.find<TimelineService>();
      timeline.addNewPostToTimeline(post);
    }
    return true;
  }

  Future<void> _handleShareSession() async {
    if (_publishing) return;
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    final data = _currentData;

    Future<void> publish() async {
      if (!mounted) return;
      setState(() {
        _publishing = true;
        _errorText = null;
      });
      try {
        final ok = widget.onPublish != null
            ? await widget.onPublish!(data)
            : await _defaultPublishToTimeline(data);
        if (!mounted) return;
        if (ok) {
          Navigator.of(context).pop();
          Sint.offAllNamed(AppRouteConstants.home);
        } else {
          setState(() {
            _publishing = false;
            _errorText = isEs
                ? 'Inicia sesión para compartir tu sesión en el Timeline.'
                : 'Sign in to share your session to the Timeline.';
          });
        }
      } catch (e, st) {
        NeomErrorLogger.recordError(
          e,
          st,
          module: 'neom_generator',
          operation: 'shareSessionToTimeline',
        );
        if (!mounted) return;
        setState(() {
          _publishing = false;
          _errorText = isEs
              ? 'No se pudo publicar tu sesión. Intenta de nuevo.'
              : 'Could not publish your session. Please try again.';
        });
      }
    }

    if (widget.onPublish != null) {
      await publish();
    } else {
      AuthGuard.protect(context, () {
        unawaited(publish());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEs = (Sint.locale?.languageCode ?? 'es') == 'es';
    final feelings = isEs ? _esFeelings : _enFeelings;
    final glow = Color(widget.initialData.glowColorValue);
    final viewH = MediaQuery.sizeOf(context).height;

    return Dialog(
      key: const ValueKey('chamber-post-session-timeline-invite'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 500,
          maxHeight: (viewH * 0.90).clamp(440.0, 780.0),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14182E), Color(0xFF0A0D1A)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: glow.withValues(alpha: 0.48),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColor.bondiBlue.withValues(alpha: 0.25),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header ──
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: glow, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEs ? 'Sesión completada' : 'Session complete',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            isEs
                                ? 'Comparte tus logros y sensaciones en el Timeline'
                                : 'Share your milestones & notes on the Timeline',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _publishing
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white54,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Live Preview of the Exclusive Session Post Card ──
                NeomSessionPostCard(
                  data: _currentData,
                  compactPreview: true,
                ),
                const SizedBox(height: 12),

                // ── Quick Feeling Chips ──
                Text(
                  isEs ? '¿Cómo te sientes al terminar?' : 'How do you feel now?',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final f in feelings)
                      ChoiceChip(
                        label: Text(
                          f,
                          style: TextStyle(
                            color: _selectedFeeling == f
                                ? Colors.white
                                : Colors.white70,
                            fontSize: 11,
                            fontWeight: _selectedFeeling == f
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        selected: _selectedFeeling == f,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        backgroundColor: Colors.white.withValues(alpha: 0.05),
                        selectedColor: glow.withValues(alpha: 0.24),
                        side: BorderSide(
                          color: _selectedFeeling == f
                              ? glow.withValues(alpha: 0.85)
                              : Colors.white12,
                        ),
                        onSelected: _publishing
                            ? null
                            : (sel) => setState(
                                () => _selectedFeeling = sel ? f : '',
                              ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Session Notes Field ──
                TextField(
                  key: const ValueKey('chamber-session-note-input'),
                  controller: _noteController,
                  enabled: !_publishing,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: isEs
                        ? 'Agrega una nota sobre tu sesión (sensaciones, claridad, intención)...'
                        : 'Add a note about your session (feelings, clarity, intention)...',
                    hintStyle: const TextStyle(
                      color: Colors.white38,
                      fontSize: 12.5,
                    ),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.34),
                    counterStyle: const TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.white12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: glow.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ),

                if (_errorText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _errorText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // ── Primary CTA: Compartir tu sesión ──
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('chamber-invite-explore-timeline'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColor.bondiBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _publishing ? null : _handleShareSession,
                    icon: _publishing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      _publishing
                          ? (isEs ? 'Publicando...' : 'Publishing...')
                          : (isEs ? 'Compartir tu sesión' : 'Share your session'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // ── Secondary Row: Solo explorar Timeline / Seguir en Cámara Neom ──
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      key: const ValueKey('chamber-invite-go-timeline-only'),
                      onPressed: _publishing
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              Sint.offAllNamed(AppRouteConstants.home);
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.explore_rounded, size: 15),
                      label: Text(
                        isEs ? 'Ver Timeline' : 'View Timeline',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('chamber-invite-stay-chamber'),
                      onPressed: _publishing
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white60,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        isEs ? 'Seguir en Cámara Neom' : 'Stay in Neom Chamber',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
