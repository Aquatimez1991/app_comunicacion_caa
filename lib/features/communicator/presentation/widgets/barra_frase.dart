import 'dart:io';
import 'package:flutter/material.dart';
import '../../application/comunicador_controller.dart';

class BarraFrase extends StatelessWidget {
  final ComunicadorController controller;
  const BarraFrase({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'Mensaje',
            child: SizedBox(
              height: 82 + 38 * scale,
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
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: state.phrase.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final picture = state.phrase[index];
                        return SizedBox(
                          width: 112,
                          child: Column(
                            children: [
                              Expanded(
                                child: picture.rutaImagenLocal.isEmpty
                                    ? const Icon(Icons.image_outlined)
                                    : Image.file(
                                        File(picture.rutaImagenLocal),
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                        cacheWidth: 150,
                                        errorBuilder: (_, _, _) =>
                                            const Icon(Icons.image_outlined),
                                      ),
                              ),
                              Text(
                                picture.texto,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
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
              TextButton.icon(
                onPressed: state.phrase.isEmpty ? null : controller.removeLast,
                icon: const Icon(Icons.backspace_outlined),
                label: const Text('Quitar último'),
              ),
              TextButton(
                onPressed: state.phrase.isEmpty ? null : controller.clear,
                child: const Text('Limpiar'),
              ),
              if (state.canUndo)
                OutlinedButton.icon(
                  onPressed: controller.undo,
                  icon: const Icon(Icons.undo),
                  label: const Text('Deshacer'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
