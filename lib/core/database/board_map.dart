import 'package:isar/isar.dart';
import '../../shared/models/pictograma.dart';
import '../../shared/models/tablero.dart';
import '../preferences/profile_settings_store.dart';
import 'isar_repository.dart';
import 'models/perfil_nino.dart';

/// Una carpeta que ya no se abre desde ningún tablero en uso.
class RetiredFolder {
  final Tablero board;

  /// Su casilla, con su imagen y su color. Nula si la retiró una versión
  /// anterior, que la borraba.
  final Pictograma? picture;

  /// Perfil al que pertenecía, o nulo si no se sabe.
  final int? owner;

  /// Tablero en uso que todavía le reserva su espacio.
  final Tablero? home;
  const RetiredFolder(this.board, {this.picture, this.owner, this.home});

  bool isSame(RetiredFolder other) =>
      board.id == other.board.id && picture?.id == other.picture?.id;
}

/// Qué tablero abre a cuál, en todos los perfiles.
///
/// Un tablero no guarda de quién es: se deduce del perfil desde el que se llega
/// a él o, si está retirado, del que recuerda su orden de casillas.
class BoardMap {
  final List<PerfilNino> profiles;
  final Map<int, Tablero> _boards;
  final Map<int, Set<int>> _opens;
  late final List<RetiredFolder> retired;
  BoardMap._(this.profiles, this._boards, this._opens);

  static Future<BoardMap> load(
    IsarRepository repository,
    ProfileSettingsStore settings,
  ) async {
    final isar = repository.isar;
    final profiles = await repository.obtenerPerfiles();
    final boards = {
      for (final board in await isar.tableros.where().findAll())
        board.id: board,
    };
    final opens = <int, Set<int>>{};
    final loose = <Pictograma>[];
    final folders = await isar.pictogramas
        .filter()
        .not()
        .abreTableroDestinoIsNull()
        .findAll();
    for (final picture in folders) {
      await picture.tableroPadre.load();
      await picture.abreTableroDestino.load();
      final parent = picture.tableroPadre.value;
      if (parent == null) {
        loose.add(picture);
      } else {
        (opens[parent.id] ??= {}).add(picture.abreTableroDestino.value!.id);
      }
    }
    final orders = <int, Map<int, List<int>>>{};
    for (final profile in profiles) {
      try {
        orders[profile.id] = (await settings.load(profile.id)).boardOrders;
      } on FormatException {
        // Preferencias ilegibles: sus carpetas quedan sin dueño conocido.
      }
    }
    final map = BoardMap._(profiles, boards, opens);
    map.retired = List.unmodifiable(map._retired(loose, orders));
    return map;
  }

  /// Tableros a los que se llega desde [from], incluidos ellos.
  Set<int> reach(Iterable<int> from) {
    final seen = <int>{}, pending = [...from];
    while (pending.isNotEmpty) {
      final id = pending.removeLast();
      if (!_boards.containsKey(id) || !seen.add(id)) continue;
      pending.addAll(_opens[id] ?? const {});
    }
    return seen;
  }

  /// Tableros que dejarían de usarse sin [folders] ni [profile].
  Set<int> onlyIn(Iterable<RetiredFolder> folders, {PerfilNino? profile}) {
    final kept = reach([
      for (final other in profiles)
        if (other.id != profile?.id) other.tableroPrincipalId,
      for (final other in retired)
        if (!folders.any(other.isSame)) other.board.id,
    ]);
    return reach([
      ?profile?.tableroPrincipalId,
      for (final folder in folders) folder.board.id,
    ]).difference(kept);
  }

  Iterable<RetiredFolder> _retired(
    List<Pictograma> loose,
    Map<int, Map<int, List<int>>> orders,
  ) sync* {
    PerfilNino? owner(int board, [int? picture]) {
      if (profiles.length == 1) return profiles.single;
      return profiles
          .where(
            (p) =>
                orders[p.id]?.entries.any(
                  (e) => e.key == board || e.value.contains(picture),
                ) ??
                false,
          )
          .firstOrNull;
    }

    for (final picture in loose) {
      final board = _boards[picture.abreTableroDestino.value!.id]!;
      final profile = owner(board.id, picture.id);
      final home = profile == null
          ? null
          : reach([profile.tableroPrincipalId])
                .where(
                  (b) => orders[profile.id]?[b]?.contains(picture.id) ?? false,
                )
                .firstOrNull;
      yield RetiredFolder(
        board,
        picture: picture,
        owner: profile?.id,
        home: _boards[home],
      );
    }

    // Lo que retiraron las versiones anteriores: el tablero quedó sin casilla.
    final orphans = _boards.keys.toSet().difference(
      reach([
        for (final profile in profiles) profile.tableroPrincipalId,
        for (final picture in loose) picture.abreTableroDestino.value!.id,
      ]),
    );
    final inside = {
      for (final id in orphans) ...reach([id]).difference({id}),
    };
    // Primero las que no están dentro de otra; después, si unas carpetas se
    // abren entre sí en círculo, una cualquiera.
    for (final id in [
      ...orphans.difference(inside),
      ...orphans.intersection(inside),
    ]) {
      if (!orphans.contains(id)) continue;
      orphans.removeAll(reach([id]));
      yield RetiredFolder(_boards[id]!, owner: owner(id)?.id);
    }
  }
}
