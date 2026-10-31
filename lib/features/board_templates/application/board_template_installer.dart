import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/preferences/profile_settings_store.dart';
import '../../../../core/resources/pictogram_pack.dart';
import '../../../../shared/models/tablero.dart';
import '../../../../shared/models/pictograma.dart';
import '../../communicator/application/board_order.dart';
import '../domain/board_template.dart';

class TemplateInstallResult {
  final int added;
  final int skipped;
  final List<String> conflicts;
  const TemplateInstallResult(this.added, this.skipped, this.conflicts);
}

class BoardTemplateInstaller {
  final IsarRepository repository;
  final PictogramPack pack;
  final ProfileSettingsStore settingsStore;
  BoardTemplateInstaller(
    this.repository, {
    PictogramPack? pack,
    ProfileSettingsStore? settingsStore,
  }) : pack = pack ?? PictogramPack.instance,
       settingsStore = settingsStore ?? ProfileSettingsStore.instance;

  static String key(String text) => text
      .trim()
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  Future<TemplateInstallResult> install(
    PerfilNino profile,
    BoardTemplate template, {
    void Function(String)? onProgress,
  }) async {
    final root = await repository.obtenerTablero(profile.tableroPrincipalId);
    if (root == null) {
      throw StateError('No se encontró el tablero de este perfil');
    }
    final boards = await repository.obtenerTablerosDelPerfil(profile);
    if (!boards.any((b) => b.id == root.id)) {
      throw StateError('Perfil no disponible');
    }
    var settings = await settingsStore.load(profile.id);
    final orders = {...settings.boardOrders};
    final pictures = <int, List<Pictograma>>{};
    for (final board in boards) {
      final list = await repository.obtenerPictogramasPorTablero(board.id);
      pictures[board.id] = list;
      orders[board.id] = preserveBoardOrder(
        list,
        orders[board.id],
        legacy: settings.legacyLayout,
      );
    }
    settings = settings.copyWith(
      boardOrders: orders,
      legacyLayout: pictures[root.id]!.isEmpty ? false : settings.legacyLayout,
      uppercase: pictures[root.id]!.isEmpty ? false : settings.uppercase,
    );
    await settingsStore.save(profile.id, settings);

    // Preparar TODOS los archivos antes de la única transacción de datos.
    final paths = <String, String>{};
    for (final search in template.searches.toSet()) {
      onProgress?.call('Preparando $search');
      paths[search] = await pack.install(search);
    }
    int added = 0, skipped = 0;
    final conflicts = <String>[];
    await repository.isar.writeTxn(() async {
      Future<void> addWord(
        Tablero parent,
        TemplateWord word, {
        Tablero? destination,
      }) async {
        final list = pictures.putIfAbsent(parent.id, () => []);
        final existing = list.where((p) => key(p.texto) == key(word.text));
        if (existing.isNotEmpty) {
          skipped++;
          return;
        }
        final last = list.fold(
          -1,
          (n, p) => p.posicionIndice > n ? p.posicionIndice : n,
        );
        final pic = Pictograma()
          ..texto = word.text
          ..rutaImagenLocal = paths[word.search]!
          ..rutaAudioLocal = ''
          ..posicionIndice = last + 1
          ..colorFondoHex = word.color;
        await repository.isar.pictogramas.put(pic);
        pic.tableroPadre.value = parent;
        await pic.tableroPadre.save();
        if (destination != null) {
          pic.abreTableroDestino.value = destination;
          await pic.abreTableroDestino.save();
        }
        list.add(pic);
        orders.putIfAbsent(parent.id, () => []).add(pic.id);
        added++;
      }

      for (final word in template.core) {
        await addWord(root, word);
      }
      for (final category in template.categories) {
        final sameName = pictures[root.id]!.where(
          (p) => key(p.texto) == key(category.title),
        );
        Tablero? destination;
        if (sameName.isNotEmpty) {
          destination = sameName.first.abreTableroDestino.value;
          if (destination == null ||
              !boards.any((b) => b.id == destination!.id)) {
            conflicts.add(category.title);
            skipped += category.words.length + 1;
            continue;
          }
          skipped++;
        } else {
          destination = Tablero()
            ..nombre = category.title
            ..cantidadColumnas = root.cantidadColumnas;
          await repository.isar.tableros.put(destination);
          await addWord(
            root,
            TemplateWord(
              category.title,
              search: category.search,
              color: '#FFD1A9',
            ),
            destination: destination,
          );
        }
        for (final word in category.words) {
          await addWord(destination, word);
        }
      }
    });
    // La vista usará este orden explícito incluso si se conserva el diseño antiguo.
    await settingsStore.save(
      profile.id,
      settings.copyWith(boardOrders: orders),
    );
    return TemplateInstallResult(added, skipped, List.unmodifiable(conflicts));
  }
}
