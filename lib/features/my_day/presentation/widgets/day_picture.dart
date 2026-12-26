import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../shared/widgets/bundled_pictogram.dart';
import '../../domain/board_words.dart';

/// Imagen de una actividad: la de su tablero o el símbolo incluido.
class DayPicture extends StatelessWidget {
  final DayWord word;
  final double size;
  const DayPicture(this.word, {super.key, this.size = double.infinity});

  @override
  Widget build(BuildContext context) {
    final path = word.picture?.rutaImagenLocal ?? '';
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: path.isEmpty
            ? _included()
            : Image.file(
                File(path),
                fit: BoxFit.contain,
                cacheWidth: 400,
                errorBuilder: (_, _, _) => _included(),
              ),
      ),
    );
  }

  Widget _included() => switch (word.symbol) {
    final symbol? => BundledPictogram(symbol, size: size),
    null => const Icon(
      Icons.image_not_supported_outlined,
      size: 36,
      color: Color(0xFF53665D),
    ),
  };
}
