import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'profile_settings.dart';

/// Preferencias locales, separadas del esquema Isar para conservar las BD existentes.
class ProfileSettingsStore {
  static final instance = ProfileSettingsStore();
  final Directory? directory;
  Future<void> _pending = Future.value();

  ProfileSettingsStore({this.directory});

  Future<void> flush() => _pending;

  Future<File> _file(int profileId) async {
    final base = directory ?? await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/profile_settings');
    await folder.create(recursive: true);
    return File('${folder.path}/$profileId.json');
  }

  Future<ProfileSettings> load(int profileId) async {
    await _pending;
    final file = await _file(profileId);
    final backup = File('${file.path}.bak');
    if (!await file.exists() && !await backup.exists()) {
      return const ProfileSettings();
    }
    for (final candidate in [file, backup]) {
      try {
        if (await candidate.exists()) {
          return ProfileSettings.fromJson(
            jsonDecode(await candidate.readAsString()) as Map<String, dynamic>,
          );
        }
      } on FormatException {
        // Intentar la copia anterior; no reconstruir silenciosamente el orden.
      } on TypeError {
        // Configuración incompatible: intentar la copia anterior.
      }
    }
    throw const FormatException(
      'No se pudieron recuperar las preferencias del perfil.',
    );
  }

  Future<void> save(int profileId, ProfileSettings settings) {
    final operation = _pending.then((_) async {
      final file = await _file(profileId);
      final temporary = File('${file.path}.tmp');
      final backup = File('${file.path}.bak');
      await temporary.writeAsString(jsonEncode(settings.toJson()), flush: true);
      if (await file.exists()) {
        // Solo se rota una versión anterior que se pueda leer.
        try {
          ProfileSettings.fromJson(
            jsonDecode(await file.readAsString()) as Map<String, dynamic>,
          );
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

  /// Descarta las preferencias de un perfil que no llegó a crearse.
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
