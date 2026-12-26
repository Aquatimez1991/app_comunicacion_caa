import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../../shared/models/family_voice.dart';
import '../../shared/models/pictograma.dart';
import '../database/isar_repository.dart';

/// Lado mayor de una foto guardada; basta para la casilla más grande.
const photoSide = 800;

/// Convierte una foto en un JPG derecho, reducido y sin metadatos.
/// Devuelve nulo si el archivo no es una imagen legible.
Uint8List? preparePhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final upright = img.bakeOrientation(decoded);
  final scale = photoSide / max(upright.width, upright.height);
  final sized = scale >= 1
      ? upright
      : img.copyResize(
          upright,
          width: max(1, (upright.width * scale).round()),
          height: max(1, (upright.height * scale).round()),
          interpolation: img.Interpolation.average,
        );
  // Un lienzo nuevo no hereda ubicación, fecha ni datos de la cámara.
  final canvas = img.Image(width: sized.width, height: sized.height)
    ..clear(img.ColorRgb8(255, 255, 255));
  return img.encodeJpg(img.compositeImage(canvas, sized), quality: 85);
}

/// Fotos y voces de la familia, guardadas en el espacio privado de la app.
class CustomMedia {
  final IsarRepository repository;
  final Directory? directory;
  const CustomMedia(this.repository, {this.directory});

  Future<String> _base() async =>
      (directory ?? await getApplicationDocumentsDirectory()).path;

  Future<File> _newFile(String kind, String extension) async {
    final folder = Directory('${await _base()}/custom_media');
    await folder.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File('${folder.path}/${kind}_$stamp$extension');
  }

  Future<String> savePhoto(Uint8List jpg) async {
    final file = await _newFile('foto', '.jpg');
    try {
      await file.writeAsBytes(jpg, flush: true);
    } catch (_) {
      // Sin espacio, por ejemplo: no dejar media foto ocupándolo.
      await deleteUnused([file.path]);
      rethrow;
    }
    return file.path;
  }

  /// Guarda una copia de la grabación [take] como voz de [picture].
  /// Con nulo vuelve la voz del dispositivo.
  Future<void> setVoice(Pictograma picture, String? take) async {
    var path = '';
    final String previous;
    try {
      if (take != null) {
        path = (await _newFile('voz', familyVoiceExtension)).path;
        await File(take).copy(path);
      }
      previous = await repository.isar.writeTxn(() async {
        final stored = await repository.isar.pictogramas.get(picture.id);
        if (stored == null) throw StateError('Pictograma ausente');
        final old = stored.rutaAudioLocal;
        await repository.isar.pictogramas.put(stored..rutaAudioLocal = path);
        return old;
      });
    } catch (_) {
      await deleteUnused([path]);
      rethrow;
    }
    await deleteUnused([previous]);
  }

  /// Borra los archivos propios de [paths] que ya no usa ningún pictograma.
  ///
  /// Nunca toca los símbolos de ARASAAC, compartidos entre tableros. No falla:
  /// un resto en disco no debe presentarse como un cambio perdido.
  Future<void> deleteUnused(Iterable<String> paths) async {
    try {
      final base = await _base();
      for (final path in paths.toSet()) {
        if (!path.startsWith('$base/custom_media/') &&
            !path.startsWith('$base/restored_media/')) {
          continue;
        }
        final used = await repository.isar.pictogramas
            .filter()
            .rutaImagenLocalEqualTo(path)
            .or()
            .rutaAudioLocalEqualTo(path)
            .count();
        final file = File(path);
        if (used == 0 && await file.exists()) await file.delete();
      }
    } catch (_) {
      // Se conserva el archivo sobrante.
    }
  }
}
