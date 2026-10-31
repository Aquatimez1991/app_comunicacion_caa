import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../shared/widgets/bundled_pictogram.dart';
import '../../application/comunicador_controller.dart';

class BarraApoyos extends StatelessWidget {
  final ComunicadorController controller;
  const BarraApoyos({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFE8EFE6),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _support('Ayuda', 'ayudar', () => controller.quick('Ayuda')),
            _support(
              'No quiero',
              'rechazar',
              () => controller.quick('No quiero'),
            ),
            _support(
              controller.state.resting ? 'Volver' : 'Descanso',
              'Descansar',
              controller.toggleRest,
            ),
            OutlinedButton.icon(
              onPressed: controller.audio.detenerOracion,
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Detener voz'),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _support(String text, String search, VoidCallback action) =>
      OutlinedButton(
        onPressed: action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _image(text, search),
              const SizedBox(width: 8),
              Text(text),
            ],
          ),
        ),
      );

  Widget _image(String text, String search) {
    final known = controller.knownSupport(
      text == 'Descanso' || text == 'Volver' ? 'Descansar' : text,
    );
    if (known == null || known.rutaImagenLocal.isEmpty) {
      return BundledPictogram(search, size: 32);
    }
    return Image.file(
      File(known.rutaImagenLocal),
      width: 32,
      height: 32,
      excludeFromSemantics: true,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => BundledPictogram(search, size: 32),
    );
  }
}
