import 'dart:async';
import 'dart:math' show pow;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:sint/sint.dart';

import '../../utils/constants/generator_translation_constants.dart';
import 'neom_sacred_glyph.dart';

/// Compact display only: editing uses the original precision, never this text.
String formatChamberFrequency(double value) {
  if (!value.isFinite) return '0';
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Wraps rather than clipping long translations or enlarged accessibility text.
class ChamberParameterLabel extends StatelessWidget {
  final String label;
  final String value;
  const ChamberParameterLabel(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 210 ||
            MediaQuery.textScalerOf(context).scale(12) > 18;
        final title = Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        );
        final detail = Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'Courier',
            fontSize: 11.5,
          ),
        );
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 2), detail],
              )
            : Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 8),
                  Flexible(child: detail),
                ],
              );
      },
    ),
  );
}

class ChamberFrequencyControl extends StatefulWidget {
  final String label;
  final double value;
  final bool selected;
  final VoidCallback onSelect;
  final ValueChanged<String> onSubmit;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final ValueChanged<double>? onStepIncrease;
  final ValueChanged<double>? onStepDecrease;
  final bool allowLargeHoldStep;
  final bool compact;

  const ChamberFrequencyControl({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelect,
    required this.onSubmit,
    required this.onIncrease,
    required this.onDecrease,
    this.onStepIncrease,
    this.onStepDecrease,
    this.allowLargeHoldStep = true,
    this.compact = false,
  });

  @override
  State<ChamberFrequencyControl> createState() =>
      _ChamberFrequencyControlState();
}

class _ChamberFrequencyControlState extends State<ChamberFrequencyControl> {
  Future<void> _edit() async {
    widget.onSelect();
    final result = await showDialog<String>(
      context: context,
      builder: (_) =>
          _FrequencyEditDialog(label: widget.label, value: widget.value),
    );
    if (mounted && result != null) widget.onSubmit(result);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.black.withValues(alpha: .4),
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: widget.onSelect,
      child: Container(
        padding: widget.compact
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
            : const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.selected ? AppColor.bondiBlue : Colors.white24,
          ),
        ),
        child: widget.compact
            ? _compactContent(context)
            : Column(
                children: [
                  Semantics(
                    selected: widget.selected,
                    button: true,
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatChamberFrequency(widget.value)} Hz',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Courier',
                      fontSize: 24,
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      AcceleratingHoldIconButton(
                        tooltip:
                            '${GeneratorTranslationConstants.decreaseControl.tr}: ${widget.label}',
                        icon: const Icon(Icons.remove),
                        onStep: widget.onDecrease,
                        onStepDelta: widget.onStepDecrease,
                        allowLargeHoldStep: widget.allowLargeHoldStep,
                      ),
                      IconButton(
                        tooltip:
                            '${GeneratorTranslationConstants.editControl.tr}: ${widget.label}',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: _edit,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      AcceleratingHoldIconButton(
                        tooltip:
                            '${GeneratorTranslationConstants.increaseControl.tr}: ${widget.label}',
                        icon: const Icon(Icons.add),
                        onStep: widget.onIncrease,
                        onStepDelta: widget.onStepIncrease,
                        allowLargeHoldStep: widget.allowLargeHoldStep,
                      ),
                    ],
                  ),
                ],
              ),
      ),
    ),
  );

  Widget _compactContent(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        widget.label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white70, fontSize: 11),
      ),
      LayoutBuilder(
        builder: (context, constraints) {
          final value = TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              foregroundColor: Colors.white,
            ),
            onPressed: _edit,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${formatChamberFrequency(widget.value)} Hz',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontFamily: 'Courier'),
              ),
            ),
          );
          final edit = Tooltip(
            message:
                '${GeneratorTranslationConstants.editControl.tr}: ${widget.label}',
            child: value,
          );
          final decrease = AcceleratingHoldIconButton(
            tooltip:
                '${GeneratorTranslationConstants.decreaseControl.tr}: ${widget.label}',
            icon: const Icon(Icons.remove, size: 19),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onStep: widget.onDecrease,
            onStepDelta: widget.onStepDecrease,
            allowLargeHoldStep: widget.allowLargeHoldStep,
          );
          final increase = AcceleratingHoldIconButton(
            tooltip:
                '${GeneratorTranslationConstants.increaseControl.tr}: ${widget.label}',
            icon: const Icon(Icons.add, size: 19),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onStep: widget.onIncrease,
            onStepDelta: widget.onStepIncrease,
            allowLargeHoldStep: widget.allowLargeHoldStep,
          );
          if (constraints.maxWidth < 148 ||
              MediaQuery.textScalerOf(context).scale(20) > 30) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                edit,
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [decrease, increase],
                ),
              ],
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              decrease,
              Expanded(child: edit),
              increase,
            ],
          );
        },
      ),
    ],
  );
}

/// Button that triggers once on tap and repeats with smooth progressive
/// acceleration while held down (both mouse press-and-hold and touch hold).
class AcceleratingHoldIconButton extends StatefulWidget {
  final Widget icon;
  final String tooltip;
  final VoidCallback onStep;
  final ValueChanged<double>? onStepDelta;
  final bool allowLargeHoldStep;
  final BoxConstraints constraints;

  const AcceleratingHoldIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onStep,
    this.onStepDelta,
    this.allowLargeHoldStep = true,
    this.constraints = const BoxConstraints(minWidth: 48, minHeight: 48),
  });

  @override
  State<AcceleratingHoldIconButton> createState() =>
      _AcceleratingHoldIconButtonState();
}

class _AcceleratingHoldIconButtonState
    extends State<AcceleratingHoldIconButton> {
  static const Duration _initialHoldDelay = Duration(milliseconds: 280);

  Timer? _timer;
  int _repeatTick = 0;
  bool _repeatedThisHold = false;
  bool _suppressNextTap = false;

  void _startHold() {
    _stopTimer();
    _repeatTick = 0;
    _repeatedThisHold = false;
    _suppressNextTap = false;
    _timer = Timer(_initialHoldDelay, _fireRepeatTick);
  }

  void _fireRepeatTick() {
    if (!mounted) return;
    _repeatedThisHold = true;
    final tick = _repeatTick++;
    final step = _stepForTick(tick);
    if (widget.onStepDelta != null) {
      widget.onStepDelta!(step);
    } else {
      widget.onStep();
    }
    final nextMs = _intervalMsForTick(tick);
    _timer = Timer(Duration(milliseconds: nextMs), _fireRepeatTick);
  }

  int _intervalMsForTick(int tick) {
    final minMs = widget.allowLargeHoldStep ? 35 : 55;
    final startMs = widget.allowLargeHoldStep ? 200.0 : 220.0;
    return (startMs * pow(0.86, tick)).round().clamp(minMs, startMs.round());
  }

  double _stepForTick(int tick) {
    if (!widget.allowLargeHoldStep) return 1.0;
    if (tick >= 50) return 10.0;
    if (tick >= 32) return 5.0;
    if (tick >= 18) return 2.0;
    return 1.0;
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _handlePointerUp(PointerUpEvent event) {
    final didRepeat = _repeatedThisHold;
    _stopTimer();
    _repeatedThisHold = false;
    if (!didRepeat) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.paintBounds.contains(event.localPosition)) {
      _suppressNextTap = true;
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_timer == null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && !box.paintBounds.inflate(24).contains(event.localPosition)) {
      _stopTimer();
      _repeatedThisHold = false;
    }
  }

  void _handlePointerCancel(PointerCancelEvent _) {
    _stopTimer();
    _repeatedThisHold = false;
    _suppressNextTap = false;
  }

  void _handlePressed() {
    if (_suppressNextTap) {
      _suppressNextTap = false;
      return;
    }
    widget.onStep();
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _startHold(),
    onPointerMove: _handlePointerMove,
    onPointerUp: _handlePointerUp,
    onPointerCancel: _handlePointerCancel,
    child: IconButton(
      tooltip: widget.tooltip,
      constraints: widget.constraints,
      onPressed: _handlePressed,
      icon: widget.icon,
    ),
  );
}

/// Generic press-and-hold accelerator wrapper for custom step widgets.
class AcceleratingHoldArea extends StatefulWidget {
  final Widget child;
  final VoidCallback onStep;
  final ValueChanged<double>? onStepDelta;
  final bool allowLargeHoldStep;

  const AcceleratingHoldArea({
    super.key,
    required this.child,
    required this.onStep,
    this.onStepDelta,
    this.allowLargeHoldStep = true,
  });

  @override
  State<AcceleratingHoldArea> createState() => _AcceleratingHoldAreaState();
}

class _AcceleratingHoldAreaState extends State<AcceleratingHoldArea> {
  Timer? _timer;
  int _repeatTick = 0;
  bool _repeatedThisHold = false;

  void _startHold() {
    _stopTimer();
    _repeatTick = 0;
    _repeatedThisHold = false;
    _timer = Timer(const Duration(milliseconds: 280), _fireRepeatTick);
  }

  void _fireRepeatTick() {
    if (!mounted) return;
    _repeatedThisHold = true;
    final tick = _repeatTick++;
    if (widget.onStepDelta != null) {
      widget.onStepDelta!(_stepForTick(tick));
    } else {
      widget.onStep();
    }
    final minMs = widget.allowLargeHoldStep ? 35 : 55;
    final startMs = widget.allowLargeHoldStep ? 200.0 : 220.0;
    final nextMs = (startMs * pow(0.86, tick)).round().clamp(minMs, startMs.round());
    _timer = Timer(Duration(milliseconds: nextMs), _fireRepeatTick);
  }

  double _stepForTick(int tick) {
    if (!widget.allowLargeHoldStep) return 1.0;
    if (tick >= 50) return 10.0;
    if (tick >= 32) return 5.0;
    if (tick >= 18) return 2.0;
    return 1.0;
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) => _startHold(),
    onPointerMove: (event) {
      if (_timer == null) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box != null &&
          !box.paintBounds.inflate(24).contains(event.localPosition)) {
        _stopTimer();
        _repeatedThisHold = false;
      }
    },
    onPointerUp: (_) {
      final didRepeat = _repeatedThisHold;
      _stopTimer();
      _repeatedThisHold = false;
      if (!didRepeat) widget.onStep();
    },
    onPointerCancel: (_) {
      _stopTimer();
      _repeatedThisHold = false;
    },
    child: widget.child,
  );
}

class _FrequencyEditDialog extends StatefulWidget {
  final String label;
  final double value;
  const _FrequencyEditDialog({required this.label, required this.value});
  @override
  State<_FrequencyEditDialog> createState() => _FrequencyEditDialogState();
}

class _FrequencyEditDialogState extends State<_FrequencyEditDialog> {
  late final TextEditingController _text;
  bool _invalid = false;
  void _submit() {
    final value = double.tryParse(_text.text.replaceAll(',', '.'));
    if (value == null || !value.isFinite) {
      setState(() => _invalid = true);
      return;
    }
    Sint.pop(value.toString());
  }

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.value.toString());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.label),
    content: TextField(
      autofocus: true,
      controller: _text,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: 'Hz',
        errorText: _invalid
            ? GeneratorTranslationConstants.invalidFrequencyControl.tr
            : null,
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Sint.pop(),
        child: Text(GeneratorTranslationConstants.cancelControl.tr),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(GeneratorTranslationConstants.applyControl.tr),
      ),
    ],
  );
}

class ChamberOctaveControl extends StatelessWidget {
  final int octave;
  final double effectiveFrequency;
  final ValueChanged<int> onChanged;
  final bool compact;
  const ChamberOctaveControl({
    super.key,
    required this.octave,
    required this.effectiveFrequency,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => compact
      ? _compactSelector(context)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChamberParameterLabel(
              GeneratorTranslationConstants.octave.tr,
              '${formatChamberFrequency(effectiveFrequency)} Hz',
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var value = -4; value <= 4; value++)
                  Semantics(
                    label: '${GeneratorTranslationConstants.octave.tr} $value',
                    child: ChoiceChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      showCheckmark: false,
                      label: Text(
                        value == 0
                            ? GeneratorTranslationConstants.octaveBase.tr
                            : value < 0
                            ? '/${1 << -value}'
                            : '${1 << value}x',
                      ),
                      selected: octave == value,
                      onSelected: (_) => onChanged(value),
                    ),
                  ),
              ],
            ),
          ],
        );

  String _label(int value) => value == 0
      ? GeneratorTranslationConstants.octaveBase.tr
      : value < 0
      ? '/${1 << -value}'
      : '${1 << value}x';

  Widget _compactSelector(BuildContext context) => InputDecorator(
    decoration: InputDecoration(
      labelText: GeneratorTranslationConstants.octave.tr,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: octave,
        isExpanded: true,
        itemHeight: null,
        menuMaxHeight: 360,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
        selectedItemBuilder: (_) => [
          for (var value = -4; value <= 4; value++)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_label(value)} · ${formatChamberFrequency(effectiveFrequency)} Hz',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
        ],
        items: [
          for (var value = -4; value <= 4; value++)
            DropdownMenuItem(
              value: value,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(_label(value)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Exposes failures rather than leaving the user with a silent failed save.
class ChamberFeedback extends StatefulWidget {
  final String playbackError;
  final String saveError;
  final Future<void> Function() onRetrySave;
  const ChamberFeedback({
    super.key,
    required this.playbackError,
    required this.saveError,
    required this.onRetrySave,
  });

  @override
  State<ChamberFeedback> createState() => _ChamberFeedbackState();
}

class _ChamberFeedbackState extends State<ChamberFeedback> {
  bool _saving = false;
  Future<void> _retry() async {
    setState(() => _saving = true);
    try {
      await widget.onRetrySave();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.playbackError.isEmpty && widget.saveError.isEmpty) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.playbackError.isNotEmpty)
              Text(
                widget.playbackError,
                style: const TextStyle(color: Colors.orangeAccent),
              ),
            if (widget.saveError.isNotEmpty) ...[
              Text(
                widget.saveError,
                style: const TextStyle(color: Colors.orangeAccent),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _saving ? null : _retry,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(GeneratorTranslationConstants.retryControl.tr),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChamberPlaybackButton extends StatelessWidget {
  final bool requested;
  final bool transitioning;
  final VoidCallback onPressed;
  final double iconSize;
  final double pulse;
  final String? symbolGlyph;
  final Color? accentColor;
  final Color? secondaryColor;
  final bool translucentBackdrop;

  const ChamberPlaybackButton({
    super.key,
    required this.requested,
    required this.transitioning,
    required this.onPressed,
    this.iconSize = 46,
    this.pulse = 0.0,
    this.symbolGlyph,
    this.accentColor,
    this.secondaryColor,
    this.translucentBackdrop = false,
  });

  @override
  Widget build(BuildContext context) {
    final label =
        (requested
                ? GeneratorTranslationConstants.stopChamber
                : GeneratorTranslationConstants.activateChamber)
            .tr;
    final clampedPulse = pulse.clamp(0.0, 1.0);
    final baseAccent = accentColor ?? AppColor.bondiBlue;
    final deepAccent = secondaryColor ?? const Color(0xFF4B0082);
    final activeColor = Color.lerp(
      baseAccent,
      Colors.white,
      clampedPulse * 0.48,
    )!;
    final ringSize = iconSize + 24;
    final hasCustomGlyph = symbolGlyph != null && symbolGlyph!.isNotEmpty;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: requested,
        label: label,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              constraints: BoxConstraints(
                minWidth: ringSize.clamp(68.0, 152.0),
                minHeight: ringSize.clamp(68.0, 152.0),
              ),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: requested
                    ? RadialGradient(
                        colors: [
                          baseAccent.withAlpha(
                            ((translucentBackdrop ? 75 : 95) +
                                    clampedPulse * 70)
                                .round(),
                          ),
                          deepAccent.withAlpha(
                            ((translucentBackdrop ? 85 : 130) +
                                    clampedPulse * 55)
                                .round(),
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.62, 1.0],
                      )
                    : RadialGradient(
                        colors: [
                          (hasCustomGlyph ? baseAccent : Colors.white)
                              .withAlpha(translucentBackdrop ? 46 : 22),
                          Colors.black.withAlpha(
                            translucentBackdrop ? 115 : 70,
                          ),
                        ],
                      ),
                border: Border.all(
                  color: requested
                      ? activeColor.withAlpha((160 + clampedPulse * 85).round())
                      : (hasCustomGlyph
                            ? baseAccent.withAlpha(140)
                            : Colors.white24),
                  width: requested ? 2.0 : 1.2,
                ),
                boxShadow: requested
                    ? [
                        BoxShadow(
                          color: baseAccent.withAlpha(
                            (80 + clampedPulse * 110).round(),
                          ),
                          blurRadius: 18 + clampedPulse * 18,
                          spreadRadius: 2 + clampedPulse * 5,
                        ),
                      ]
                    : (hasCustomGlyph
                          ? [
                              BoxShadow(
                                color: baseAccent.withAlpha(55),
                                blurRadius: 12,
                              ),
                            ]
                          : null),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (transitioning)
                    SizedBox(
                      width: iconSize + 16,
                      height: iconSize + 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: baseAccent,
                      ),
                    ),
                  if (hasCustomGlyph)
                    NeomSacredGlyph(
                      glyph: symbolGlyph!,
                      size: iconSize * 0.80,
                      color: requested ? activeColor : Colors.white,
                      glowColor: baseAccent,
                      shadows: [
                        Shadow(
                          color: baseAccent.withAlpha(requested ? 235 : 140),
                          blurRadius: requested ? (14 + clampedPulse * 12) : 8,
                        ),
                      ],
                    )
                  else
                    FaIcon(
                      FontAwesomeIcons.om,
                      size: iconSize,
                      color: requested ? activeColor : Colors.white70,
                      shadows: requested
                          ? [
                              Shadow(
                                color: baseAccent.withAlpha(220),
                                blurRadius: 12 + clampedPulse * 10,
                              ),
                            ]
                          : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact circular icon-only microphone button for voice frequency detection.
/// Sits cleanly between the Root Frequency and Binaural Beat controls to
/// maximize vertical room for the concentric Neom Generator circular dial.
class ChamberVoiceMicButton extends StatelessWidget {
  final bool recording;
  final VoidCallback onPressed;

  const ChamberVoiceMicButton({
    super.key,
    required this.recording,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tooltip = recording
        ? GeneratorTranslationConstants.stopVoiceDetection.tr
        : GeneratorTranslationConstants.detectMyVoice.tr;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        toggled: recording,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: recording
                    ? Colors.redAccent.withAlpha(45)
                    : Colors.black.withAlpha(115),
                border: Border.all(
                  color: recording
                      ? Colors.redAccent
                      : AppColor.bondiBlue.withAlpha(130),
                  width: recording ? 1.8 : 1.2,
                ),
                boxShadow: recording
                    ? [
                        BoxShadow(
                          color: Colors.redAccent.withAlpha(90),
                          blurRadius: 14,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                recording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 24,
                color: recording ? Colors.redAccent : AppColor.bondiBlue,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
