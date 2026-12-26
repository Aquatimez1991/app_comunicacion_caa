import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Un archivo JSON por perfil, fuera del esquema Isar para conservar las BD
/// existentes. Escribe en orden y guarda la versión anterior.
abstract class ProfileJsonStore<T> {
  final Directory? directory;
  Future<void> _pending = Future.value();
  ProfileJsonStore({this.directory});

  /// Carpeta dentro del espacio privado de la aplicación.
  String get folderName;

  /// Lo que hay si todavía no se ha guardado nada.
  T get initial;
  String get unreadable;
  T decode(Map<String, dynamic> json);
  Map<String, dynamic> encode(T value);

  Future<void> flush() => _pending;

  Future<File> _file(int profileId) async {
    final base = directory ?? await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/$folderName');
    await folder.create(recursive: true);
    return File('${folder.path}/$profileId.json');
  }

  Future<T> load(int profileId) async {
    await _pending;
    final file = await _file(profileId);
    final backup = File('${file.path}.bak');
    if (!await file.exists() && !await backup.exists()) return initial;
    for (final candidate in [file, backup]) {
      try {
        if (await candidate.exists()) {
          return decode(
            jsonDecode(await candidate.readAsString()) as Map<String, dynamic>,
          );
        }
      } on FormatException {
        // Intentar la copia anterior; no reconstruir silenciosamente.
      } on TypeError {
        // Contenido incompatible: intentar la copia anterior.
      }
    }
    throw FormatException(unreadable);
  }

  Future<void> save(int profileId, T value) {
    final operation = _pending.then((_) async {
      final file = await _file(profileId);
      final temporary = File('${file.path}.tmp');
      final backup = File('${file.path}.bak');
      await temporary.writeAsString(jsonEncode(encode(value)), flush: true);
      if (await file.exists()) {
        // Solo se rota una versión anterior que se pueda leer.
        try {
          decode(jsonDecode(await file.readAsString()) as Map<String, dynamic>);
          if (await backup.exists()) await backup.delete();
          await file.rename(backup.path);
        } on FormatException {
          await file.delete();
        } on TypeError {
          await file.delete();
        }
      }
      await temporary.rename(file.path);
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  /// Descarta lo guardado de un perfil que no llegó a crearse.
  Future<void> delete(int profileId) {
    final operation = _pending.then((_) async {
      final file = await _file(profileId);
      for (final path in [file.path, '${file.path}.bak', '${file.path}.tmp']) {
        final candidate = File(path);
        if (await candidate.exists()) await candidate.delete();
      }
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}
