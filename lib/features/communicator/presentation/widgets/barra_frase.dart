import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../shared/models/pictograma.dart';
import '../../application/comunicador_controller.dart';

/// El mensaje que se está construyendo y sus acciones.
class BarraFrase extends StatefulWidget {
  final ComunicadorController controller;

  /// Todo en una fila, para dejar altura al tablero con la pantalla tumbada.
  final bool compact;
  const BarraFrase({super.key, required this.controller, this.compact = false});
  @override
  State<BarraFrase> createState() => _BarraFraseState();
}

class _BarraFraseState extends State<BarraFrase> {
  final _scroll = ScrollController();
  int _shown = 0;
  (bool, String?)? _layout;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// La palabra recién añadida siempre queda a la vista.
  void _followLast() {
    final state = widget.controller.state, length = state.phrase.length;
    // Girar la pantalla o cambiar de apoyo cambia el ancho disponible.
    final layout = (widget.compact, state.quickMessage);
    if (length > _shown || layout != _layout) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
    _shown = length;
    _layout = layout;
  }

  @override
  Widget build(BuildContext context) {
    _followLast();
    return widget.compact ? _row(context) : _stacked(context);
  }

  Widget _stacked(BuildContext context) {
    final controller = widget.controller, state = controller.state;
    final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                // Deja sitio al menos para una palabra de la frase.
                ?_quick(
                  scale,
                  math.max(
                    constraints.maxWidth / 2,
                    constraints.maxWidth - 124,
                  ),
                ),
                Expanded(
                  child: _message(height: 82 + 38 * scale, width: (_) => 112),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: state.phrase.isEmpty ? null : controller.speak,
                icon: const Icon(Icons.volume_up_outlined),
                label: const Text('Hablar'),
              ),
              _removeLast(),
              _clear(),
              if (state.canUndo) _undo(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context) {
    final controller = widget.controller, state = controller.state;
    final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: state.phrase.isEmpty ? null : controller.speak,
            style: FilledButton.styleFrom(minimumSize: const Size(128, 72)),
            icon: const Icon(Icons.volume_up_outlined),
            label: const Text('Hablar'),
          ),
          const SizedBox(width: 12),
          ?_quick(scale),
          Expanded(
            child: _message(
              height: 72 + 24 * scale,
              width: (text) => _labelWidth(context, text).clamp(96, 190),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Deshacer solo existe con la frase vacía: ocupa el sitio de
              // Quitar último y nada se mueve. En el de Limpiar, un doble
              // toque desharía lo que acaba de limpiar.
              Stack(
                children: [
                  Visibility(
                    visible: !state.canUndo,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: _removeLast(),
                  ),
                  if (state.canUndo) Positioned.fill(child: _undo()),
                ],
              ),
              _clear(),
            ],
          ),
        ],
      ),
    );
  }

  /// El apoyo rápido se lee junto a la frase, sin empujar las casillas.
  Widget? _quick(double scale, [double available = double.infinity]) {
    final state = widget.controller.state, text = state.quickMessage;
    if (text == null || state.phrase.isEmpty) return null;
    return Container(
      constraints: BoxConstraints(maxWidth: math.min(150 * scale, available)),
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EFE6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Semantics(
        liveRegion: true,
        // Solo se reduce si una palabra no cabe entera en una pantalla estrecha.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 134 * scale),
            child: Text(
              text,
              textWidthBasis: TextWidthBasis.longestLine,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
      ),
    );
  }

  static const _labelStyle = TextStyle(fontSize: 18);

  double _labelWidth(BuildContext context, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(_labelStyle),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width + 8;
    painter.dispose();
    return width;
  }

  Widget _message({
    required double height,
    required double Function(String text) width,
  }) {
    final state = widget.controller.state;
    return Semantics(
      label: 'Mensaje',
      child: SizedBox(
        height: height,
        child: state.phrase.isEmpty
            ? Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  state.quickMessage ?? 'Tu mensaje aparece aquí',
                  style: const TextStyle(
                    fontSize: 20,
                    color: Color(0xFF43594D),
                  ),
                ),
              )
            // Una fila, y no una lista perezosa: hay que saber dónde acaba.
            : SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final picture in state.phrase)
                      SizedBox(
                        width: width(picture.texto),
                        child: _word(picture),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _word(Pictograma picture) => Column(
    children: [
      Expanded(
        child: picture.rutaImagenLocal.isEmpty
            ? const Icon(Icons.image_outlined)
            : Image.file(
                File(picture.rutaImagenLocal),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                cacheWidth: 150,
                errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
              ),
      ),
      Text(picture.texto, textAlign: TextAlign.center, style: _labelStyle),
    ],
  );

  Widget _removeLast() => TextButton.icon(
    onPressed: widget.controller.state.phrase.isEmpty
        ? null
        : widget.controller.removeLast,
    icon: const Icon(Icons.backspace_outlined),
    label: const Text('Quitar último'),
  );

  Widget _clear() => TextButton(
    onPressed: widget.controller.state.phrase.isEmpty
        ? null
        : widget.controller.clear,
    child: const Text('Limpiar'),
  );

  Widget _undo() => OutlinedButton.icon(
    onPressed: widget.controller.undo,
    icon: const Icon(Icons.undo),
    label: const Text('Deshacer'),
  );
}
