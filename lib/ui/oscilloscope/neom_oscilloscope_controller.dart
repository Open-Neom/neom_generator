import 'package:flutter/services.dart';
import 'package:neom_commons/utils/constants/app_page_id_constants.dart';
import 'package:sint/sint.dart';

import '../../engine/neom_frequency_painter_engine.dart';
import '../../utils/musical_note_helper.dart';
import '../neom_generator_controller.dart';

class NeomOscilloscopeController extends SintController {
  NeomOscilloscopeController({NeomFrequencyPainterEngine? initialEngine})
      : _initialEngine = initialEngine;

  final NeomFrequencyPainterEngine? _initialEngine;
  late NeomFrequencyPainterEngine painterEngine;
  bool _ownsPainterEngine = false;

  static Object? _safeRouteArguments() {
    try {
      return Sint.arguments;
    } catch (_) {
      return null;
    }
  }

  // Controles visuales
  final RxDouble waveThickness = 1.8.obs;
  final RxDouble waveScale = 0.4.obs;
  final RxDouble timeScale = 1.0.obs;
  final RxBool isPaused = false.obs;
  final RxBool showGrid = true.obs;
  final RxBool showGlow = true.obs;
  final RxBool triggerLock = true.obs;
  final RxBool dualChannel = false.obs;
  final RxDouble a4ReferenceHz = MusicalNoteHelper.standardA4.obs;

  // Para el gesto de pausa
  final RxBool isLongPressing = false.obs;

  // Samples congelados (ya ordenados cronológicamente) cuando se pausa
  List<double> frozenSamples = [];
  List<double> frozenLeftSamples = [];
  List<double> frozenRightSamples = [];

  // Rango de controles
  static const double thicknessMin = 0.5;
  static const double thicknessMax = 5.0;
  static const double scaleMin = 0.1;
  static const double scaleMax = 0.9;
  static const double timeScaleMin = 0.25;
  static const double timeScaleMax = 4.0;

  @override
  void onInit() {
    super.onInit();

    // Forzar landscape al entrar
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Ocultar barras del sistema para fullscreen inmersivo
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Get the live engine from the generator controller (permanent singleton)
    final args = _safeRouteArguments();
    if (_initialEngine != null) {
      painterEngine = _initialEngine;
    } else if (Sint.isRegistered<NeomGeneratorController>()) {
      painterEngine = Sint.find<NeomGeneratorController>().painterEngine;
    } else if (args is NeomFrequencyPainterEngine) {
      painterEngine = args;
    } else {
      painterEngine = NeomFrequencyPainterEngine();
      _ownsPainterEngine = true;
    }
  }

  @override
  void onClose() {
    if (_ownsPainterEngine) {
      painterEngine.dispose();
    }
    // Restaurar orientación normal
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Restaurar UI del sistema
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    waveThickness.close();
    waveScale.close();
    timeScale.close();
    isPaused.close();
    showGrid.close();
    showGlow.close();
    triggerLock.close();
    dualChannel.close();
    a4ReferenceHz.close();
    isLongPressing.close();

    super.onClose();
  }

  NeomGeneratorController? get _generatorController {
    if (!Sint.isRegistered<NeomGeneratorController>()) return null;
    try {
      return Sint.find<NeomGeneratorController>();
    } catch (_) {
      return null;
    }
  }

  // --- TELEMETRÍA ACÚSTICA Y MUSICAL ---

  bool get isAudioPlaying {
    if (painterEngine.audioSession.isPlaying) return true;
    try {
      return _generatorController?.isPlaying.value ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Active carrier / left-ear frequency in Hz (falls back to dialed generator Hz).
  double get activeLeftHz {
    final sessionHz = painterEngine.audioSession.leftHz;
    if (sessionHz.isFinite && sessionHz > 0) return sessionHz;
    try {
      final freq = _generatorController?.currentFreq.value ?? 0.0;
      if (freq.isFinite && freq > 0) return freq;
    } catch (_) {}
    return 0.0;
  }

  /// Active binaural beat difference in Hz.
  double get activeBeatHz {
    final session = painterEngine.audioSession;
    if (session.isPlaying && session.beatHz.isFinite) {
      return session.beatHz.abs();
    }
    try {
      final beat = _generatorController?.currentBeat.value ?? 0.0;
      if (beat.isFinite && beat > 0) return beat;
    } catch (_) {}
    return 0.0;
  }

  /// Active right-ear frequency in Hz.
  double get activeRightHz {
    final sessionHz = painterEngine.audioSession.rightHz;
    if (sessionHz.isFinite && sessionHz > 0) return sessionHz;
    final left = activeLeftHz;
    if (left <= 0) return 0.0;
    return left + activeBeatHz;
  }

  double get activeSubHz {
    final sub = painterEngine.audioSession.subHz;
    return (sub.isFinite && sub > 0) ? sub : 0.0;
  }

  MusicalNoteMatch? get nearestNote => MusicalNoteHelper.fromFrequency(
        activeLeftHz,
        a4ReferenceHz: a4ReferenceHz.value,
      );

  MusicalNoteMatch? get nearestRightNote {
    if (activeBeatHz < 0.05) return null;
    return MusicalNoteHelper.fromFrequency(
      activeRightHz,
      a4ReferenceHz: a4ReferenceHz.value,
    );
  }

  String get eegBandName => MusicalNoteHelper.eegBandLabel(activeBeatHz);

  OscilloscopeSignalMetrics get currentMetrics =>
      MusicalNoteHelper.computeMetrics(displaySamples);

  // --- ACCIONES ---

  void _captureFrozenSnapshot() {
    frozenSamples = painterEngine.copyOrderedSamples();
    frozenLeftSamples = painterEngine.copyOrderedLeftSamples();
    frozenRightSamples = painterEngine.copyOrderedRightSamples();
  }

  void togglePause() {
    if (!isPaused.value) {
      _captureFrozenSnapshot();
    }
    isPaused.toggle();
    update([AppPageIdConstants.oscilloscope]);
  }

  void onLongPressStart() {
    isLongPressing.value = true;
    if (!isPaused.value) {
      _captureFrozenSnapshot();
    }
    isPaused.value = true;
    update([AppPageIdConstants.oscilloscope]);
  }

  void onLongPressEnd() {
    isLongPressing.value = false;
    isPaused.value = false;
    update([AppPageIdConstants.oscilloscope]);
  }

  void setWaveThickness(double value) {
    if (!value.isFinite) return;
    waveThickness.value = value.clamp(thicknessMin, thicknessMax);
    update([AppPageIdConstants.oscilloscope]);
  }

  void setWaveScale(double value) {
    if (!value.isFinite) return;
    waveScale.value = value.clamp(scaleMin, scaleMax);
    update([AppPageIdConstants.oscilloscope]);
  }

  void setTimeScale(double value) {
    if (!value.isFinite) return;
    timeScale.value = value.clamp(timeScaleMin, timeScaleMax);
    update([AppPageIdConstants.oscilloscope]);
  }

  void toggleGrid() {
    showGrid.toggle();
    update([AppPageIdConstants.oscilloscope]);
  }

  void toggleGlow() {
    showGlow.toggle();
    update([AppPageIdConstants.oscilloscope]);
  }

  void toggleTriggerLock() {
    triggerLock.toggle();
    update([AppPageIdConstants.oscilloscope]);
  }

  void toggleDualChannel() {
    dualChannel.toggle();
    update([AppPageIdConstants.oscilloscope]);
  }

  /// Toggles concert pitch reference between standard A4 = 440 Hz and A4 = 432 Hz.
  void toggleA4Reference() {
    a4ReferenceHz.value = a4ReferenceHz.value == MusicalNoteHelper.standardA4
        ? MusicalNoteHelper.verdiA4
        : MusicalNoteHelper.standardA4;
    update([AppPageIdConstants.oscilloscope]);
  }

  void increaseThickness() {
    setWaveThickness(waveThickness.value + 0.3);
  }

  void decreaseThickness() {
    setWaveThickness(waveThickness.value - 0.3);
  }

  void increaseScale() {
    setWaveScale(waveScale.value + 0.05);
  }

  void decreaseScale() {
    setWaveScale(waveScale.value - 0.05);
  }

  void increaseTimeScale() {
    setTimeScale(timeScale.value + 0.25);
  }

  void decreaseTimeScale() {
    setTimeScale(timeScale.value - 0.25);
  }

  /// Samples a dibujar (vivos o congelados)
  List<double> get displaySamples {
    if (isPaused.value && frozenSamples.isNotEmpty) {
      return frozenSamples;
    }
    return painterEngine.samples;
  }

  List<double> get displayLeftSamples {
    if (isPaused.value && frozenLeftSamples.isNotEmpty) {
      return frozenLeftSamples;
    }
    return painterEngine.leftSamples;
  }

  List<double> get displayRightSamples {
    if (isPaused.value && frozenRightSamples.isNotEmpty) {
      return frozenRightSamples;
    }
    return painterEngine.rightSamples;
  }

  /// Write index into [displaySamples] (`-1` when already chronologically ordered).
  int get displayWriteIndex =>
      (isPaused.value && frozenSamples.isNotEmpty) ? -1 : painterEngine.writeIndex;

  /// Revision of what [displaySamples] returns.
  ///
  /// Held constant while paused so the frozen trace does not redraw, and
  /// tracking the engine while live so every new sample does.
  int get displayRevision =>
      (isPaused.value && frozenSamples.isNotEmpty) ? -1 : painterEngine.sampleRevision;

  void exitFullscreen() {
    Sint.back();
  }
}
