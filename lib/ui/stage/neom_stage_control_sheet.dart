import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sint/sint.dart';

import '../../data/stage/neom_stage_sync_service.dart';
import '../../data/stage/neom_stage_web_bridge.dart';
import '../../domain/models/neom_stage_state.dart';
import '../neom_generator_controller.dart';
import '../widgets/cyberneom_neo_om_icon.dart';
import 'neom_stage_qr_card.dart';

/// Opens the compact Cyberneom Multi-Screen Stage control dialog/sheet from
/// Cámara Neom (Web, Mobile, or Fullscreen Immersion).
Future<void> showNeomStageControlSheet(
  BuildContext context,
  NeomGeneratorController controller,
) {
  final isWide = MediaQuery.sizeOf(context).width >= 740;
  if (isWide) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660, maxHeight: 590),
          child: _NeomStageControlPanel(controller: controller, isDialog: true),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.86,
        ),
        child: _NeomStageControlPanel(controller: controller, isDialog: false),
      ),
    ),
  );
}

class _NeomStageControlPanel extends StatefulWidget {
  final NeomGeneratorController controller;
  final bool isDialog;

  const _NeomStageControlPanel({
    required this.controller,
    required this.isDialog,
  });

  @override
  State<_NeomStageControlPanel> createState() => _NeomStageControlPanelState();
}

class _NeomStageControlPanelState extends State<_NeomStageControlPanel> {
  final _service = NeomStageSyncService.instance;
  final _promoLabelCtrl = TextEditingController();
  final _joinCodeCtrl = TextEditingController();
  bool _launching = false;
  String _feedback = '';
  bool _feedbackError = false;

  bool get _isEs => (Sint.locale?.languageCode ?? 'es') == 'es';

  @override
  void initState() {
    super.initState();
    _promoLabelCtrl.text = _service.promoLabel.value;
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await _service.refreshDetectedDisplays();
    if (!_service.isHosting.value) {
      await _service.startHosting(widget.controller);
    }
  }

  @override
  void dispose() {
    _promoLabelCtrl.dispose();
    _joinCodeCtrl.dispose();
    super.dispose();
  }

  void _setFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _feedback = message;
      _feedbackError = isError;
    });
  }

  Future<void> _copyShareUrl() async {
    final url = _service.shareUrl();
    await Clipboard.setData(ClipboardData(text: url));
    _setFeedback(
      _isEs
          ? 'Enlace Stage copiado: $url'
          : 'Stage link copied: $url',
    );
  }

  Future<void> _launchAllScreens() async {
    setState(() => _launching = true);
    try {
      if (kIsWeb) {
        final opened = await _service.launchOnAllDetectedDisplays(
          widget.controller,
        );
        if (opened > 0) {
          _setFeedback(
            _isEs
                ? '$opened pantalla(s) sincronizadas lanzadas.'
                : '$opened synchronized screen(s) launched.',
          );
        } else {
          _setFeedback(
            _isEs
                ? 'Permite ventanas emergentes o escanea el QR desde otra pantalla.'
                : 'Allow pop-ups or scan the QR from another screen.',
            isError: true,
          );
        }
      } else {
        Navigator.of(context).pop();
        await Sint.toNamed(
          '/stage',
          arguments: <String, dynamic>{
            'code': _service.stageCode.value,
            'role': NeomStageRole.immersion.name,
            'promo': _service.promoEnabled.value,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  Future<void> _launchRole(NeomStageRole role) async {
    if (kIsWeb) {
      final ok = await _service.launchSingleScreen(
        widget.controller,
        role: role,
      );
      _setFeedback(
        ok
            ? (_isEs
                  ? 'Ventana ${role.label('es')} abierta.'
                  : '${role.label('en')} window opened.')
            : (_isEs
                  ? 'Tu navegador bloqueó la ventana; activa pop-ups o copia el enlace.'
                  : 'Browser blocked the pop-up; allow pop-ups or copy the link.'),
        isError: !ok,
      );
    } else {
      Navigator.of(context).pop();
      await Sint.toNamed(
        '/stage',
        arguments: <String, dynamic>{
          'code': _service.stageCode.value,
          'role': role.name,
          'promo': _service.promoEnabled.value,
        },
      );
    }
  }

  Future<void> _launchKiosk() async {
    final kioskUrl = NeomStageState.buildStageUrl(
      baseOrigin: _service.baseOrigin,
      promo: true,
      kiosk: true,
      label: _promoLabelCtrl.text.trim(),
    );
    if (kIsWeb) {
      final ok = NeomStageWebBridge.openDisplayWindow(
        url: kioskUrl,
        windowName: 'cyberneom_stage_kiosk',
        width: 1280,
        height: 720,
      );
      await Clipboard.setData(ClipboardData(text: kioskUrl));
      _setFeedback(
        ok
            ? (_isEs
                  ? 'Ventana Kiosk abierta y enlace copiado ($kioskUrl).'
                  : 'Kiosk window opened & link copied ($kioskUrl).')
            : (_isEs
                  ? 'Enlace Kiosk copiado ($kioskUrl). Permite pop-ups para abrirlo aquí.'
                  : 'Kiosk link copied ($kioskUrl). Allow pop-ups to open it here.'),
        isError: !ok,
      );
    } else {
      Navigator.of(context).pop();
      await Sint.toNamed(
        '/stage',
        arguments: <String, dynamic>{
          'kiosk': true,
          'promo': true,
          'label': _promoLabelCtrl.text.trim(),
        },
      );
    }
  }

  Future<void> _joinAnotherStage() async {
    final clean = NeomStageState.sanitizeCode(_joinCodeCtrl.text);
    if (!NeomStageState.isValidCode(clean)) {
      _setFeedback(
        _isEs
            ? 'Ingresa un código válido de 4 a 12 caracteres.'
            : 'Enter a valid 4–12 character code.',
        isError: true,
      );
      return;
    }
    Navigator.of(context).pop();
    await Sint.toNamed(
      '/stage',
      arguments: <String, dynamic>{
        'code': clean,
        'role': NeomStageRole.immersion.name,
        'promo': _service.promoEnabled.value,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = widget.isDialog;
    final radius = isWide
        ? BorderRadius.circular(22)
        : const BorderRadius.vertical(top: Radius.circular(24));

    return Container(
      key: const ValueKey('neom-stage-control-sheet'),
      decoration: BoxDecoration(
        color: const Color(0xF5080D1B),
        borderRadius: radius,
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.36),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 32,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
            child: Row(
              children: [
                const CyberneomNeoOmIcon(
                  size: 26,
                  color: Colors.white,
                  glowColor: Color(0xFF38BDF8),
                  glowSigma: 3,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEs
                            ? 'Cyberneom Stage · Multipantalla'
                            : 'Cyberneom Stage · Multi-Screen',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Obx(() {
                        final live = _service.isHosting.value;
                        final cloud = _service.cloudSynced.value;
                        final label = !live
                            ? (_isEs ? 'Iniciando sala…' : 'Starting stage…')
                            : cloud
                            ? (_isEs
                                  ? 'Sincronización activa · Local (<5 ms) + Nube'
                                  : 'Live sync · Local (<5 ms) + Cloud')
                            : (_isEs
                                  ? 'Sincronización local activa (<5 ms)'
                                  : 'Local sync active (<5 ms)');
                        return Text(
                          label,
                          style: TextStyle(
                            color: cloud
                                ? const Color(0xFF64FFDA)
                                : const Color(0xFF38BDF8),
                            fontSize: 11.5,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: _isEs ? 'Cerrar' : 'Close',
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),

          // Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 215, child: _buildQrAndCodeColumn()),
                        const SizedBox(width: 18),
                        Expanded(child: _buildControlsColumn()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildQrAndCodeColumn(),
                        const SizedBox(height: 14),
                        _buildControlsColumn(),
                      ],
                    ),
            ),
          ),

          if (_feedback.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              color: (_feedbackError
                      ? const Color(0xFFFFB74D)
                      : const Color(0xFF64FFDA))
                  .withValues(alpha: 0.12),
              child: Text(
                _feedback,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _feedbackError
                      ? const Color(0xFFFFD180)
                      : const Color(0xFF64FFDA),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          // Footer
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(
              children: [
                Obx(
                  () => _service.isHosting.value
                      ? TextButton.icon(
                          key: const ValueKey('neom-stage-stop-btn'),
                          onPressed: () async {
                            await _service.stopHosting(deleteCloudDoc: true);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          icon: const Icon(
                            Icons.stop_circle_outlined,
                            size: 16,
                            color: Colors.redAccent,
                          ),
                          label: Text(
                            _isEs ? 'Detener Stage' : 'Stop Stage',
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    _isEs ? 'Seguir en Cámara Neom' : 'Keep in Neom Chamber',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrAndCodeColumn() {
    return Obx(() {
      final code = _service.stageCode.value;
      final url = _service.shareUrl();
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            NeomStageQrCode(
              key: const ValueKey('neom-stage-host-qr'),
              data: url,
              size: 138,
            ),
            const SizedBox(height: 10),
            Text(
              _isEs ? 'CÓDIGO DE SALA' : 'STAGE CODE',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              code.isEmpty ? '------' : code,
              key: const ValueKey('neom-stage-code-text'),
              style: const TextStyle(
                fontFamily: 'Courier',
                color: Color(0xFF64FFDA),
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 3.5,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('neom-stage-copy-url-btn'),
                onPressed: _copyShareUrl,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: Text(
                  _isEs ? 'Copiar enlace /stage' : 'Copy /stage link',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isEs
                  ? 'Abre cyberneom.xyz/stage en cualquier TV, iPad o proyector sin iniciar sesión.'
                  : 'Open cyberneom.xyz/stage on any TV, tablet, or projector with no login.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10.5,
                height: 1.3,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildControlsColumn() {
    final locale = _isEs ? 'es' : 'en';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Layout mode selector
        Text(
          _isEs ? 'Distribución de pantallas' : 'Screen distribution',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Obx(() {
          final current = _service.layoutMode.value;
          return Wrap(
            spacing: 6,
            runSpacing: 6,
            children: NeomStageLayoutMode.values.map((m) {
              final selected = m == current;
              return ChoiceChip(
                key: ValueKey('neom-stage-layout-${m.name}'),
                label: Text(
                  m.label(locale),
                  style: TextStyle(
                    color: selected ? Colors.black : Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                selected: selected,
                selectedColor: const Color(0xFF64FFDA),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                side: BorderSide(
                  color: selected ? const Color(0xFF64FFDA) : Colors.white24,
                ),
                visualDensity: VisualDensity.compact,
                onSelected: (_) => _service.updateConfig(layout: m),
              );
            }).toList(),
          );
        }),
        const SizedBox(height: 12),

        // 2. Detected screens & primary launcher
        Row(
          children: [
            Text(
              _isEs ? 'Pantallas detectadas' : 'Detected screens',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: _service.refreshDetectedDisplays,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 14,
                      color: Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isEs ? 'Detectar' : 'Detect',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Obx(() {
          final displays = _service.detectedDisplays;
          if (displays.isEmpty) {
            return Text(
              _isEs
                  ? '1 pantalla activa · Escanea el QR para sumar TVs, tablets o proyectores.'
                  : '1 active screen · Scan the QR to add TVs, tablets, or projectors.',
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            );
          }
          return Wrap(
            spacing: 6,
            runSpacing: 6,
            children: displays.map((d) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: d.isPrimary
                        ? const Color(0xFF64FFDA).withValues(alpha: 0.4)
                        : const Color(0xFF38BDF8).withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      d.isPrimary
                          ? Icons.laptop_mac_rounded
                          : Icons.tv_rounded,
                      size: 13,
                      color: d.isPrimary
                          ? const Color(0xFF64FFDA)
                          : const Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${d.label} · ${d.resolutionLabel}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        }),
        const SizedBox(height: 10),

        // Main launch CTA
        ElevatedButton.icon(
          key: const ValueKey('neom-stage-launch-all-btn'),
          onPressed: _launching ? null : _launchAllScreens,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF38BDF8),
            foregroundColor: const Color(0xFF060913),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: Icon(
            kIsWeb ? Icons.cast_connected_rounded : Icons.fullscreen_rounded,
            size: 18,
          ),
          label: Text(
            kIsWeb
                ? (_isEs
                      ? 'Detectar y proyectar en todas las pantallas'
                      : 'Detect & project on all screens')
                : (_isEs
                      ? 'Abrir vista Stage en esta pantalla'
                      : 'Open Stage view on this screen'),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),

        // Individual role launchers
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _miniActionChip(
              key: const ValueKey('neom-stage-open-immersion'),
              icon: Icons.auto_awesome_rounded,
              label: _isEs ? '+ Inmersión' : '+ Immersion',
              onTap: () => _launchRole(NeomStageRole.immersion),
            ),
            _miniActionChip(
              key: const ValueKey('neom-stage-open-telemetry'),
              icon: Icons.show_chart_rounded,
              label: _isEs ? '+ Telemetría & Nota' : '+ Telemetry & Note',
              onTap: () => _launchRole(NeomStageRole.telemetry),
            ),
            _miniActionChip(
              key: const ValueKey('neom-stage-open-kiosk'),
              icon: Icons.storefront_rounded,
              label: _isEs ? 'Modo Kiosk Promo' : 'Promo Kiosk Mode',
              onTap: _launchKiosk,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 3. Promotional QR overlay settings
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(
                () => Row(
                  children: [
                    const Icon(
                      Icons.qr_code_2_rounded,
                      size: 17,
                      color: Color(0xFF64FFDA),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isEs
                            ? 'Mostrar tarjeta QR promocional en pantallas'
                            : 'Show promotional QR overlay on screens',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Switch(
                      key: const ValueKey('neom-stage-promo-switch'),
                      value: _service.promoEnabled.value,
                      activeThumbColor: const Color(0xFF64FFDA),
                      onChanged: (v) => _service.updateConfig(promo: v),
                    ),
                  ],
                ),
              ),
              TextField(
                controller: _promoLabelCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                maxLength: 100,
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: _isEs
                      ? 'Mensaje en pantalla (ej. Escanea para continuar en tu teléfono)'
                      : 'On-screen CTA message',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 11.5,
                  ),
                  filled: true,
                  fillColor: Colors.black26,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (v) => _service.updateConfig(label: v),
                onChanged: (v) => _service.promoLabel.value = v.trim(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 4. Compact join another code row
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _joinCodeCtrl,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontFamily: 'Courier',
                  color: Colors.white,
                  fontSize: 12.5,
                  letterSpacing: 1.5,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: _isEs
                      ? 'Unirse a otro código (ej. NEOM42)'
                      : 'Join another code (e.g. NEOM42)',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 11.5,
                    fontFamily: null,
                    letterSpacing: 0,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.white12),
                  ),
                ),
                onSubmitted: (_) => _joinAnotherStage(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _joinAnotherStage,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                _isEs ? 'Sincronizar' : 'Join',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniActionChip({
    Key? key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: const Color(0xFF64FFDA)),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
