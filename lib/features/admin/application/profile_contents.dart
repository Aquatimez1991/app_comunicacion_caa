import 'package:flutter/services.dart';
import '../../../core/database/board_map.dart';
import '../../../core/database/isar_repository.dart';
import '../../../core/database/models/perfil_nino.dart';
import '../../../core/media/custom_media.dart';
import '../../../core/preferences/profile_settings_store.dart';
import '../../../core/resources/pictogram_pack.dart';
import '../../../shared/models/pictograma.dart';
import '../../../shared/models/tablero.dart';
import '../../board_templates/application/board_template_installer.dart';
import '../../board_templates/data/default_board_catalog.dart';
import '../../communicator/application/board_order.dart';
import '../../my_day/data/day_store.dart';
import '../../voice_lab/voice_sample_service.dart';

/// Una carpeta retirada y lo que hay dentro, para reconocerla.
class RetiredFolderContents {
  final RetiredFolder folder;

  /// Casillas, contando las de sus subcarpetas.
  final int pictures;

  /// Las primeras palabras de la carpeta.
  final List<String> words;
  const RetiredFolderContents(this.folder, this.pictures, this.words);
}

/// Lo que se perdería al borrar un perfil.
class ProfileSummary {
  final int boards, pictures, retiredFolders, otherProfiles;
  const ProfileSummary({
    required this.boards,
    required this.pictures,
    required this.retiredFolders,
    required this.otherProfiles,
  });
}

/// Todo lo que pertenece a un perfil: retirar y recuperar sus carpetas, y
/// borrar sin dejar restos ni tocar lo de los demás.
class ProfileContents {
  final IsarRepository repository;
  final ProfileSettingsStore settingsStore;
  final DayStore dayStore;
  final CustomMedia media;
  final PictogramPack pack;
  final VoiceSampleBackend voiceSample;
  ProfileContents(
    this.repository, {
    ProfileSettingsStore? settingsStore,
    DayStore? dayStore,
    CustomMedia? media,
    PictogramPack? pack,
    VoiceSampleBackend? voiceSample,
  }) : settingsStore = settingsStore ?? ProfileSettingsStore.instance,
       dayStore = dayStore ?? DayStore.instance,
       media = media ?? CustomMedia(repository),
       pack = pack ?? PictogramPack.instance,
       voiceSample = voiceSample ?? NativeVoiceSampleBackend();

  Future<BoardMap> _map() => BoardMap.load(repository, settingsStore);

  /// Las casillas de [boards] y las que abrían [folders].
  Future<List<Pictograma>> _pictures(
    Iterable<int> boards,
    Iterable<RetiredFolder> folders,
  ) async => [
    for (final id in boards)
      ...await repository.obtenerPictogramasPorTablero(id),
    for (final folder in folders) ?folder.picture,
  ];

  // --- Carpetas retiradas

  /// Las de este perfil y las que no se sabe de quién eran.
  Future<List<RetiredFolderContents>> retiredFolders(PerfilNino profile) async {
    final map = await _map();
    final result = <RetiredFolderContents>[];
    for (final folder in map.retired) {
      if (folder.owner != null && folder.owner != profile.id) continue;
      final words = await repository.obtenerPictogramasPorTablero(
        folder.board.id,
      );
      final inside = map.onlyIn([folder]).difference({folder.board.id});
      final pictures = words.length + (await _pictures(inside, [])).length;
      // Un tablero vacío y sin casilla no tiene nada que recuperar.
      if (pictures == 0 && folder.picture == null) continue;
      result.add(
        RetiredFolderContents(folder, pictures, [
          for (final word in words.take(4)) word.texto,
        ]),
      );
    }
    return result;
  }

  /// Retira la carpeta que abre [picture] sin borrar nada: la casilla pierde su
  /// tablero, y este le sigue reservando el espacio.
  Future<void> retire(PerfilNino profile, Pictograma picture) async {
    final parent = picture.tableroPadre.value?.id;
    final settings = await settingsStore.load(profile.id);
    // Si antes estuvo en otro tablero, solo cuenta el espacio de este.
    await settingsStore.save(
      profile.id,
      settings.copyWith(
        boardOrders: {
          for (final MapEntry(key: board, value: order)
              in settings.boardOrders.entries)
            board: board == parent ? order : vacateSlot(order, picture.id),
        },
      ),
    );
    await repository.isar.writeTxn(picture.tableroPadre.reset);
  }

  /// Devuelve la carpeta a su espacio, o al final del tablero principal si ya
  /// no existe. Responde con el tablero donde quedó.
  Future<Tablero> recover(PerfilNino profile, RetiredFolder folder) async {
    final target =
        folder.home ??
        await repository.obtenerTablero(profile.tableroPrincipalId);
    if (target == null) throw StateError('Perfil sin tablero principal');
    final isNew = folder.picture == null;
    final picture = folder.picture ?? await _newTile(folder.board, target);
    await repository.isar.writeTxn(() async {
      if (isNew) await repository.isar.pictogramas.put(picture);
      picture.tableroPadre.value = target;
      await picture.tableroPadre.save();
      if (isNew) {
        picture.abreTableroDestino.value = folder.board;
        await picture.abreTableroDestino.save();
      }
    });
    return target;
  }

  /// Casilla para una carpeta que perdió la suya: el símbolo de la plantilla
  /// si es una de ellas, o la primera imagen que contiene.
  Future<Pictograma> _newTile(Tablero board, Tablero target) async {
    final siblings = await repository.obtenerPictogramasPorTablero(target.id);
    final words = await repository.obtenerPictogramasPorTablero(board.id);
    final category = DefaultBoardCatalog.all
        .expand((template) => template.categories)
        .where(
          (c) =>
              BoardTemplateInstaller.key(c.title) ==
              BoardTemplateInstaller.key(board.nombre),
        )
        .firstOrNull;
    return Pictograma()
      ..texto = board.nombre
      ..rutaImagenLocal = category != null
          ? await pack.install(category.search)
          : words
                    .map((w) => w.rutaImagenLocal)
                    .where((path) => path.isNotEmpty)
                    .firstOrNull ??
                ''
      ..rutaAudioLocal = ''
      ..colorFondoHex = category == null ? '#FFFFFF' : '#FFD1A9'
      ..posicionIndice =
          siblings.fold(
            -1,
            (n, p) => p.posicionIndice > n ? p.posicionIndice : n,
          ) +
          1;
  }

  /// Borra para siempre una carpeta retirada, con sus fotos y sus voces.
  Future<void> deleteFolder(PerfilNino profile, RetiredFolder folder) async {
    final map = await _map();
    if (!map.retired.any(folder.isSame)) throw StateError('Carpeta en uso');
    final boards = map.onlyIn([folder]);
    final pictures = await _pictures(boards, [folder]);
    final settings = await settingsStore.load(profile.id);
    try {
      final agenda = await dayStore.load(profile.id);
      final used = pictures.where((p) => agenda.uses(p.id));
      if (used.isNotEmpty) {
        await dayStore.save(
          profile.id,
          used.fold(agenda, (day, p) => day.detach(p.id, p.texto)),
        );
      }
    } on FormatException {
      // «Mi día» ilegible no impide ordenar el tablero.
    }
    await repository.isar.writeTxn(() async {
      await _deleteBoards(boards, pictures);
      // Isar puede dar los mismos números a otro tablero o a otro símbolo.
      await settingsStore.save(
        profile.id,
        settings.copyWith(
          boardOrders: {
            for (final MapEntry(key: board, value: order)
                in settings.boardOrders.entries)
              if (!boards.contains(board))
                board: folder.picture == null
                    ? order
                    : vacateSlot(order, folder.picture!.id),
          },
        ),
      );
    });
    await _deleteMedia(pictures);
  }

  // --- El perfil entero

  Future<ProfileSummary> summary(PerfilNino profile) async {
    final map = await _map();
    final boards = await repository.obtenerTablerosDelPerfil(profile);
    return ProfileSummary(
      boards: boards.length,
      pictures: (await _pictures(boards.map((b) => b.id), [])).length,
      retiredFolders: map.retired.where((f) => f.owner == profile.id).length,
      otherProfiles: map.profiles.length - 1,
    );
  }

  /// Borra el perfil y todo lo que solo es suyo.
  Future<void> deleteProfile(PerfilNino profile) async {
    final map = await _map();
    final folders = map.retired.where((f) => f.owner == profile.id).toList();
    final boards = map.onlyIn(folders, profile: profile);
    final pictures = await _pictures(boards, folders);
    try {
      // Está fuera de la base de datos: si no se puede borrar, no se borra nada.
      await voiceSample.delete(profile.id);
    } on MissingPluginException {
      // Solo existe en Android.
    }
    await repository.isar.writeTxn(() async {
      await _deleteBoards(boards, pictures);
      await repository.isar.perfilNinos.delete(profile.id);
      // Dentro de la transacción: Isar puede dar el mismo número a otro
      // perfil, que no debe heredar nada.
      await settingsStore.delete(profile.id);
      await dayStore.delete(profile.id);
    });
    await _deleteMedia(pictures);
  }

  Future<void> _deleteBoards(Set<int> boards, List<Pictograma> pictures) async {
    await repository.isar.pictogramas.deleteAll([
      for (final picture in pictures) picture.id,
    ]);
    await repository.isar.tableros.deleteAll(boards.toList());
  }

  Future<void> _deleteMedia(List<Pictograma> pictures) => media.deleteUnused([
    for (final picture in pictures) ...[
      picture.rutaImagenLocal,
      picture.rutaAudioLocal,
    ],
  ]);
}
