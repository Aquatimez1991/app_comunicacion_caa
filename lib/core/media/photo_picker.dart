import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'custom_media.dart';

/// Entrega fotos ya preparadas con [preparePhoto], o nulo si no se eligió.
abstract class PhotoPicker {
  Future<Uint8List?> pick({required bool camera});

  /// Foto pendiente si Android cerró la app mientras la cámara estaba abierta.
  Future<Uint8List?> recover();
}

class DevicePhotoPicker implements PhotoPicker {
  const DevicePhotoPicker();

  /// Nombre que usa image_picker: carpeta por foto elegida o archivo de cámara.
  static final _temporary = RegExp(
    r'[/\\][0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}(\d*\.\w+)?$',
  );

  @override
  Future<Uint8List?> pick({required bool camera}) async => _consume(
    await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      // Android reduce la foto sin cargarla entera en memoria.
      maxWidth: photoSide.toDouble(),
      maxHeight: photoSide.toDouble(),
      imageQuality: 95,
      requestFullMetadata: false,
    ),
  );

  @override
  Future<Uint8List?> recover() async => Platform.isAndroid
      ? _consume((await ImagePicker().retrieveLostData()).file)
      : null;

  Future<Uint8List?> _consume(XFile? picked) async {
    if (picked == null) return null;
    // Antes de convertirla: no debe alcanzar a una foto que se tome después.
    final leftovers = [File(picked.path), ...await _temporaries()];
    try {
      final photo = await compute(preparePhoto, await picked.readAsBytes());
      if (photo == null) throw const FormatException('Imagen no compatible');
      return photo;
    } finally {
      await _delete(leftovers);
    }
  }

  /// Originales que deja el selector: conservan la ubicación y ocupan megas.
  static Future<List<FileSystemEntity>> _temporaries() async {
    try {
      final cache = await getTemporaryDirectory();
      return await cache
          .list()
          .where((entry) => _temporary.hasMatch(entry.path))
          .toList();
    } on FileSystemException {
      return [];
    }
  }

  static Future<void> _delete(List<FileSystemEntity> entries) async {
    for (final entry in entries) {
      try {
        if (await entry.exists()) await entry.delete(recursive: true);
      } on FileSystemException {
        // Android también vacía esta carpeta.
      }
    }
  }
}
