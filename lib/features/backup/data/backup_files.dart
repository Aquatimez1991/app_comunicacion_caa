import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../application/backup_service.dart';

/// Lugar elegido por el adulto: Descargas, una memoria USB o su nube.
abstract class BackupFiles {
  /// Devuelve `false` si el adulto cancela.
  Future<bool> save(Uint8List bytes, String name);

  /// Devuelve `null` si el adulto cancela.
  Future<Uint8List?> open();
}

/// Usa el selector de documentos de Android; no pide permiso de almacenamiento.
class AndroidBackupFiles implements BackupFiles {
  static const channel = MethodChannel('tuki_tuki/backup');
  const AndroidBackupFiles();

  @override
  Future<bool> save(Uint8List bytes, String name) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/tuki_backup_export.zip');
    try {
      await file.writeAsBytes(bytes, flush: true);
      return await channel.invokeMethod<bool>('export', {
            'path': file.path,
            'name': name,
          }) ??
          false;
    } on MissingPluginException {
      throw const BackupException('Las copias están disponibles en Android.');
    } on PlatformException {
      throw const BackupException(
        'No se pudo guardar en ese lugar. La copia no está hecha; prueba otra carpeta.',
      );
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<Uint8List?> open() async {
    String? path;
    try {
      path = await channel.invokeMethod<String>('import', {
        'maxBytes': BackupService.maxBytes * 2,
      });
      return path == null ? null : await File(path).readAsBytes();
    } on MissingPluginException {
      throw const BackupException('Las copias están disponibles en Android.');
    } on PlatformException {
      throw const BackupException(
        'No se pudo leer ese archivo. No se cambió nada.',
      );
    } finally {
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    }
  }
}
