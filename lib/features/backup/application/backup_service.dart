import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/database/isar_repository.dart';
import '../../../core/database/models/config_app.dart';
import '../../../core/database/models/perfil_nino.dart';
import '../../../core/preferences/profile_settings.dart';
import '../../../core/preferences/profile_settings_store.dart';
import '../../../shared/models/pictograma.dart';
import '../../../shared/models/tablero.dart';
import '../../my_day/data/day_store.dart';
import '../../my_day/domain/day_agenda.dart';

/// Error con un mensaje listo para mostrar al adulto.
class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

class BackupFile {
  final Uint8List bytes;
  final String name;
  final int profiles;

  /// Pictogramas cuya imagen ya faltaba en el dispositivo al hacer la copia.
  final int withoutImage;
  const BackupFile(this.bytes, this.name, this.profiles, this.withoutImage);
}

class RestoreResult {
  final List<PerfilNino> profiles;

  /// Perfiles cuya voz elegida no existe en este dispositivo.
  final List<String> voiceReset;
  const RestoreResult(this.profiles, this.voiceReset);
}

class _BackupPicture {
  final String text;
  final String? image, audio, color;
  final int position;
  final int? opens;
  const _BackupPicture({
    required this.text,
    required this.image,
    required this.audio,
    required this.color,
    required this.position,
    required this.opens,
  });
}

class _BackupBoard {
  final String name;
  final int columns;

  /// Índices de [pictures]; `null` es un espacio reservado.
  final List<int?>? order;
  final List<_BackupPicture> pictures;
  const _BackupBoard(this.name, this.columns, this.order, this.pictures);
}

class BackupProfile {
  final String name;
  final String? _food, _activity;
  final bool _femaleVoice;
  final String _avatar;
  final ProfileSettings _settings;
  final int _root;
  final List<_BackupBoard> _boards;

  /// «Mi día», o nulo si la copia es anterior.
  final Map? _day;
  const BackupProfile._(
    this.name,
    this._food,
    this._activity,
    this._femaleVoice,
    this._avatar,
    this._settings,
    this._root,
    this._boards,
    this._day,
  );
  int get pictures => _boards.fold(0, (n, b) => n + b.pictures.length);
}

/// Copia ya comprobada: crearla no escribe nada en el dispositivo.
class BackupContents {
  final DateTime createdAt;
  final List<BackupProfile> profiles;
  final Map<String, Uint8List> _media;
  const BackupContents._(this.createdAt, this.profiles, this._media);
}

/// Copia portátil de todos los perfiles: tableros, orden, preferencias, días
/// preparados y medios.
/// No incluye el PIN, su código de recuperación ni la prueba de voz.
class BackupService {
  static const _format = 'tuki-tuki-copia';
  static const _version = 1;
  static const _manifest = 'copia.json';
  static const _audioTypes = {'mp3', 'wav', 'm4a', 'aac', 'ogg'};
  static const maxBytes = 100 * 1024 * 1024;
  static const _damaged = BackupException(
    'Este archivo no es una copia de Tuki Tuki o está dañado. No se cambió nada.',
  );

  final IsarRepository repository;
  final ProfileSettingsStore settingsStore;
  final DayStore dayStore;
  final Directory? directory;
  final Future<List<Map<String, String>>> Function() voices;
  BackupService(
    this.repository, {
    ProfileSettingsStore? settingsStore,
    DayStore? dayStore,
    this.directory,
    Future<List<Map<String, String>>> Function()? voices,
  }) : settingsStore = settingsStore ?? ProfileSettingsStore.instance,
       dayStore = dayStore ?? DayStore.instance,
       voices = voices ?? (() => AudioService().availableVoices());

  static String? _imageType(Uint8List bytes) {
    bool starts(List<int> magic) =>
        bytes.length > magic.length &&
        Iterable<int>.generate(magic.length).every((i) => bytes[i] == magic[i]);
    if (starts([137, 80, 78, 71])) return 'png';
    if (starts([255, 216, 255])) return 'jpg';
    return null;
  }

  Future<DayAgenda?> _day(int profileId) async {
    try {
      return await dayStore.load(profileId);
    } on FormatException {
      // Unos días ilegibles no deben impedir guardar los tableros.
      return null;
    }
  }

  Future<BackupFile> create() async {
    final profiles = await repository.obtenerPerfiles();
    if (profiles.isEmpty) {
      throw const BackupException('Todavía no hay perfiles que guardar.');
    }
    final archive = Archive();
    final media = <String, String?>{};
    var withoutImage = 0, total = 0;

    Future<String?> addMedia(String path, {required bool image}) async {
      if (path.isEmpty) return null;
      if (media.containsKey(path)) return media[path];
      final file = File(path);
      if (!await file.exists()) return media[path] = null;
      final bytes = await file.readAsBytes();
      final suffix = path.split('.').last.toLowerCase();
      final type = image
          ? _imageType(bytes)
          : bytes.isNotEmpty && _audioTypes.contains(suffix)
          ? suffix
          : null;
      if (type == null) return media[path] = null;
      total += bytes.length;
      if (total > maxBytes) {
        throw const BackupException(
          'Los tableros ocupan demasiado para una sola copia.',
        );
      }
      final name = 'media/${media.length}.$type';
      archive.add(ArchiveFile.noCompress(name, bytes.length, bytes));
      return media[path] = name;
    }

    final entries = <Map<String, dynamic>>[];
    for (final profile in profiles) {
      final settings = await settingsStore.load(profile.id);
      var boards = await repository.obtenerTablerosDelPerfil(profile);
      var root = boards.indexWhere((b) => b.id == profile.tableroPrincipalId);
      if (root < 0) {
        // Tablero raíz perdido: se conservan el perfil y sus preferencias.
        boards = [Tablero()..nombre = 'Principal de ${profile.nombre}'];
        root = 0;
      }
      final boardIndex = {
        for (var i = 0; i < boards.length; i++) boards[i].id: i,
      };
      final boardEntries = <Map<String, dynamic>>[];
      final places = <int, List<int>>{};
      for (final board in boards) {
        final pictures = await repository.obtenerPictogramasPorTablero(
          board.id,
        );
        final pictureIndex = {
          for (var i = 0; i < pictures.length; i++) pictures[i].id: i,
        };
        final pictureEntries = <Map<String, dynamic>>[];
        for (final picture in pictures) {
          final image = await addMedia(picture.rutaImagenLocal, image: true);
          if (image == null) withoutImage++;
          places[picture.id] = [boardEntries.length, pictureEntries.length];
          pictureEntries.add({
            'text': picture.texto,
            'image': image,
            'audio': await addMedia(picture.rutaAudioLocal, image: false),
            'position': picture.posicionIndice,
            'color': picture.colorFondoHex,
            'opens': boardIndex[picture.abreTableroDestino.value?.id],
          });
        }
        boardEntries.add({
          'name': board.nombre,
          'columns': board.cantidadColumnas,
          'order': settings.boardOrders[board.id]
              ?.map((id) => pictureIndex[id])
              .toList(),
          'pictures': pictureEntries,
        });
      }
      entries.add({
        'name': profile.nombre,
        'favoriteFood': profile.comidaFavorita,
        'favoriteActivity': profile.actividadFavorita,
        'femaleVoice': profile.vozFemenina,
        'avatar': profile.avatarHexColor,
        'settings': settings.toJson()..remove('boardOrders'),
        'rootBoard': root,
        'boards': boardEntries,
        // Añadido sin cambiar de versión: quien no lo conoce, lo ignora.
        'day': (await _day(profile.id))?.export((id) => places[id]),
      });
    }
    final now = DateTime.now();
    archive.add(
      ArchiveFile.string(
        _manifest,
        jsonEncode({
          'format': _format,
          'version': _version,
          'createdAt': now.toIso8601String(),
          'profiles': entries,
        }),
      ),
    );
    final bytes = ZipEncoder().encodeBytes(archive);
    // Una copia que no se puede volver a leer no debe entregarse como válida.
    read(bytes);
    return BackupFile(
      bytes,
      'tuki-tuki-copia-${now.toIso8601String().substring(0, 10)}.zip',
      profiles.length,
      withoutImage,
    );
  }

  /// Comprueba el archivo completo antes de permitir la restauración.
  BackupContents read(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      Uint8List content(String name) {
        final entry = archive.find(name);
        if (entry == null || !entry.isFile || entry.size > maxBytes) {
          throw _damaged;
        }
        final data = entry.readBytes();
        // archive 4.0.9 ignora `verify`; la integridad se comprueba aquí.
        if (data == null || getCrc32(data) != entry.crc32) throw _damaged;
        return data;
      }

      final json = jsonDecode(utf8.decode(content(_manifest))) as Map;
      if (json['format'] != _format) throw _damaged;
      if ((json['version'] as int) > _version) {
        throw const BackupException(
          'La copia se hizo con una versión más nueva de Tuki Tuki. Actualiza la aplicación para restaurarla.',
        );
      }
      final media = <String, Uint8List>{};
      String? useMedia(Object? value, {required bool image}) {
        if (value == null) return null;
        final name = value as String;
        final data = media[name] ??= content(name);
        final valid = image
            ? _imageType(data) != null
            : _audioTypes.contains(name.split('.').last);
        if (!valid) throw _damaged;
        return name;
      }

      int within(Object? value, int length) {
        final index = value as int;
        if (index < 0 || index >= length) throw _damaged;
        return index;
      }

      final profiles = <BackupProfile>[];
      for (final profile in (json['profiles'] as List).cast<Map>()) {
        final rawBoards = (profile['boards'] as List).cast<Map>();
        final boards = <_BackupBoard>[];
        for (final board in rawBoards) {
          final pictures = [
            for (final picture in (board['pictures'] as List).cast<Map>())
              _BackupPicture(
                text: picture['text'] as String,
                image: useMedia(picture['image'], image: true),
                audio: useMedia(picture['audio'], image: false),
                color: picture['color'] as String?,
                position: picture['position'] as int,
                opens: picture['opens'] == null
                    ? null
                    : within(picture['opens'], rawBoards.length),
              ),
          ];
          boards.add(
            _BackupBoard(
              board['name'] as String,
              board['columns'] as int,
              (board['order'] as List?)
                  ?.map((i) => i == null ? null : within(i, pictures.length))
                  .toList(),
              pictures,
            ),
          );
        }
        final day = profile['day'] as Map?;
        if (day != null) {
          DayAgenda.fromJson(
            day,
            picture: (place) {
              final [board, picture] = (place as List).cast<int>();
              return within(
                picture,
                boards[within(board, boards.length)].pictures.length,
              );
            },
          );
        }
        profiles.add(
          BackupProfile._(
            profile['name'] as String,
            profile['favoriteFood'] as String?,
            profile['favoriteActivity'] as String?,
            profile['femaleVoice'] as bool,
            profile['avatar'] as String,
            ProfileSettings.fromJson(
              (profile['settings'] as Map).cast<String, dynamic>(),
            ),
            within(profile['rootBoard'], boards.length),
            boards,
            day,
          ),
        );
      }
      if (profiles.isEmpty) throw _damaged;
      return BackupContents._(
        DateTime.parse(json['createdAt'] as String),
        List.unmodifiable(profiles),
        media,
      );
    } on BackupException {
      rethrow;
    } catch (_) {
      // Formato ajeno, tipos inesperados o ZIP truncado: nada se ha escrito.
      throw _damaged;
    }
  }

  Future<Set<(String?, String?)>> _availableVoices() async {
    try {
      final list = await voices().timeout(const Duration(seconds: 5));
      return {for (final v in list) (v['name'], v['locale'])};
    } catch (_) {
      return {};
    }
  }

  /// Añade los perfiles de la copia. Nunca modifica ni sustituye los existentes.
  Future<RestoreResult> restore(BackupContents contents) async {
    final base = directory ?? await getApplicationDocumentsDirectory();
    final folder = Directory(
      '${base.path}/restored_media/${DateTime.now().microsecondsSinceEpoch}',
    );
    final created = <int>[];
    try {
      final available =
          contents.profiles.any((p) => p._settings.voiceName != null)
          ? await _availableVoices()
          : const <(String?, String?)>{};
      await folder.create(recursive: true);
      final paths = <String, String>{};
      for (final entry in contents._media.entries) {
        // El nombre local se genera aquí; no se usa ninguna ruta de la copia.
        final suffix =
            _imageType(entry.value) ?? entry.key.split('.').last.toLowerCase();
        final file = File('${folder.path}/${paths.length}.$suffix');
        await file.writeAsBytes(entry.value, flush: true);
        paths[entry.key] = file.path;
      }
      final names = (await repository.obtenerPerfiles())
          .map((p) => p.nombre.toLowerCase())
          .toSet();
      String uniqueName(String name) {
        var candidate = name;
        for (var n = 1; !names.add(candidate.toLowerCase()); n++) {
          candidate = n == 1 ? '$name (copia)' : '$name (copia $n)';
        }
        return candidate;
      }

      final profiles = <PerfilNino>[];
      final voiceReset = <String>[];
      final isar = repository.isar;
      await isar.writeTxn(() async {
        for (final source in contents.profiles) {
          final boards = [
            for (final board in source._boards)
              Tablero()
                ..nombre = board.name
                ..cantidadColumnas = board.columns,
          ];
          for (final board in boards) {
            await isar.tableros.put(board);
          }
          final orders = <int, List<int>>{};
          final pictureIds = <List<int>>[];
          for (var b = 0; b < boards.length; b++) {
            final ids = <int>[];
            for (final item in source._boards[b].pictures) {
              final picture = Pictograma()
                ..texto = item.text
                ..rutaImagenLocal = paths[item.image] ?? ''
                ..rutaAudioLocal = paths[item.audio] ?? ''
                ..posicionIndice = item.position
                ..colorFondoHex = item.color;
              ids.add(await isar.pictogramas.put(picture));
              picture.tableroPadre.value = boards[b];
              await picture.tableroPadre.save();
              if (item.opens case final target?) {
                picture.abreTableroDestino.value = boards[target];
                await picture.abreTableroDestino.save();
              }
            }
            pictureIds.add(ids);
            // Los huecos usan IDs negativos: Isar nunca se los dará a un símbolo.
            var hole = 0;
            final order = source._boards[b].order;
            if (order != null) {
              orders[boards[b].id] = [
                for (final index in order) index == null ? --hole : ids[index],
              ];
            }
          }
          final profile = PerfilNino()
            ..nombre = uniqueName(source.name)
            ..comidaFavorita = source._food
            ..actividadFavorita = source._activity
            ..vozFemenina = source._femaleVoice
            ..avatarHexColor = source._avatar
            ..tableroPrincipalId = boards[source._root].id;
          await isar.perfilNinos.put(profile);
          created.add(profile.id);
          var settings = source._settings.copyWith(boardOrders: orders);
          if (settings.voiceName != null &&
              !available.contains((settings.voiceName, settings.voiceLocale))) {
            // Una voz ausente dejaría el comunicador sin habla.
            settings = settings.copyWith(clearVoice: true);
            voiceReset.add(profile.nombre);
          }
          // Dentro de la transacción: si falla, tampoco queda el perfil a medias.
          await settingsStore.save(profile.id, settings);
          if (source._day case final day?) {
            await dayStore.save(
              profile.id,
              DayAgenda.fromJson(
                day,
                picture: (place) {
                  final [board, picture] = (place as List).cast<int>();
                  return pictureIds[board][picture];
                },
              ),
            );
          }
          profiles.add(profile);
        }
        final config = await isar.configApps.get(1) ?? ConfigApp();
        await isar.configApps.put(config..isFirstRun = false);
      });
      return RestoreResult(profiles, voiceReset);
    } catch (_) {
      for (final id in created) {
        await settingsStore.delete(id);
        await dayStore.delete(id);
      }
      if (await folder.exists()) await folder.delete(recursive: true);
      throw const BackupException(
        'No se pudo restaurar la copia. Los perfiles que ya tenías no cambiaron.',
      );
    }
  }
}
