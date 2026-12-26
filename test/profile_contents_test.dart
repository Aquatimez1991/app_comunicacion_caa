import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/media/custom_media.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/resources/pictogram_pack.dart';
import 'package:app_comunicacion_caa/features/admin/application/profile_contents.dart';
import 'package:app_comunicacion_caa/features/backup/application/backup_service.dart';
import 'package:app_comunicacion_caa/features/board_templates/application/board_template_installer.dart';
import 'package:app_comunicacion_caa/features/board_templates/data/default_board_catalog.dart';
import 'package:app_comunicacion_caa/features/communicator/application/board_order.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/features/voice_lab/voice_sample_service.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/isar.dart';

class FakeSample extends NativeVoiceSampleBackend {
  final deleted = <int>[];
  Object? failure;
  @override
  Future<void> delete(int profileId) async {
    if (failure case final failure?) throw failure;
    deleted.add(profileId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  late IsarRepository repository;
  late ProfileSettingsStore settings;
  late DayStore days;
  late FakeSample sample;
  late ProfileContents contents;
  late PerfilNino ana;

  setUpAll(initializeTestIsar);
  void open() {
    settings = ProfileSettingsStore(directory: folder);
    days = DayStore(directory: folder);
    sample = FakeSample();
    contents = ProfileContents(
      repository,
      settingsStore: settings,
      dayStore: days,
      media: CustomMedia(repository, directory: folder),
      pack: PictogramPack(directory: folder),
      voiceSample: sample,
    );
  }

  Future<void> install(PerfilNino profile) => BoardTemplateInstaller(
    repository,
    settingsStore: settings,
    pack: PictogramPack(directory: folder),
  ).install(profile, DefaultBoardCatalog.essential);

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('tuki_contents_');
    repository = await openTestRepository(folder, 'contents');
    open();
    ana = await repository.crearPerfil('Ana', null, null, true, '#A9DDF9');
    await install(ana);
  });
  tearDown(() async {
    await repository.isar.close(deleteFromDisk: true);
    await folder.delete(recursive: true);
  });

  Future<List<Pictograma>> tiles(int board) =>
      repository.obtenerPictogramasPorTablero(board);
  Future<Pictograma> tile(int board, String text) async =>
      (await tiles(board)).firstWhere((p) => p.texto == text);

  /// El tablero como se ve: los huecos son nulos.
  Future<List<String?>> seen(PerfilNino profile, int board) async {
    final pictures = await tiles(board);
    final order = preserveBoardOrder(
      pictures,
      (await settings.load(profile.id)).boardOrders[board],
      legacy: false,
    );
    return [
      for (final id in order)
        pictures.where((p) => p.id == id).firstOrNull?.texto,
    ];
  }

  Future<String> own(String name) async {
    final file = File('${folder.path}/custom_media/$name');
    await file.parent.create(recursive: true);
    await file.writeAsBytes([1, 2, 3]);
    return file.path;
  }

  Future<void> change(Pictograma picture, void Function(Pictograma) edit) {
    edit(picture);
    return repository.isar.writeTxn(
      () => repository.isar.pictogramas.put(picture),
    );
  }

  /// Lo que hace la administración al volver a mostrar el tablero.
  Future<void> reload(PerfilNino profile) async {
    final current = await settings.load(profile.id);
    final orders = {...current.boardOrders};
    for (final b in await repository.obtenerTablerosDelPerfil(profile)) {
      orders[b.id] = preserveBoardOrder(
        await tiles(b.id),
        orders[b.id],
        legacy: false,
      );
    }
    await settings.save(profile.id, current.copyWith(boardOrders: orders));
  }

  /// Una carpeta con una palabra, como la crea el editor.
  Future<Tablero> addFolder(
    PerfilNino profile,
    int parent,
    String name, {
    String word = 'Dentro',
    String image = '',
  }) async {
    final board = await repository.crearTableroSecundario(name);
    await repository.guardarNuevoPictograma(
      tableroPadre: (await repository.obtenerTablero(parent))!,
      texto: name,
      rutaImagenLocal: '',
      rutaAudioLocal: '',
      posicionIndice: 90,
      abreTableroDestino: board,
    );
    await repository.guardarNuevoPictograma(
      tableroPadre: board,
      texto: word,
      rutaImagenLocal: image,
      rutaAudioLocal: '',
      posicionIndice: 0,
    );
    await reload(profile);
    return board;
  }

  Future<List<String>> retired(PerfilNino profile) async => [
    for (final item in await contents.retiredFolders(profile))
      item.folder.board.nombre,
  ];

  group('carpetas', () {
    test('retirar y recuperar deja todo donde estaba', () async {
      final root = ana.tableroPrincipalId;
      final food = await tile(root, 'Comida y bebida');
      final photo = await own('foto_1.jpg');
      await change(food, (p) => p.rutaImagenLocal = photo);
      final board = food.abreTableroDestino.value!.id;
      final before = await seen(ana, root), inside = await seen(ana, board);

      await contents.retire(ana, food);
      final after = await seen(ana, root);
      expect(after, hasLength(before.length));
      expect(after[before.indexOf('Comida y bebida')], isNull);
      expect(
        (await repository.obtenerTablerosDelPerfil(ana)).map((b) => b.id),
        isNot(contains(board)),
      );
      expect(File(photo).existsSync(), isTrue);

      final item = (await contents.retiredFolders(ana)).single;
      expect(item.folder.home!.id, root);
      expect(item.pictures, inside.length);
      expect(item.words, inside.take(4));

      final target = await contents.recover(ana, item.folder);
      expect(target.id, root);
      expect(await seen(ana, root), before);
      expect(await seen(ana, board), inside);
      final back = await tile(root, 'Comida y bebida');
      expect(back.id, food.id);
      expect(back.rutaImagenLocal, photo);
      expect(back.abreTableroDestino.value!.id, board);
      expect(await contents.retiredFolders(ana), isEmpty);
    });

    test('vuelve al último tablero en el que estuvo', () async {
      final root = ana.tableroPrincipalId;
      final needs = await tile(root, 'Necesidades');
      final target = needs.abreTableroDestino.value!;
      await addFolder(ana, root, 'Parque');
      final park = await tile(root, 'Parque');
      // El editor la cambia de tablero; el principal conserva su hueco.
      await repository.isar.writeTxn(() async {
        park.tableroPadre.value = target;
        await park.tableroPadre.save();
      });
      final current = await settings.load(ana.id);
      await settings.save(
        ana.id,
        current.copyWith(
          boardOrders: {
            ...current.boardOrders,
            target.id: [...current.boardOrders[target.id]!, park.id],
          },
        ),
      );
      final before = [await seen(ana, root), await seen(ana, target.id)];

      await contents.retire(ana, await tile(target.id, 'Parque'));
      final item = (await contents.retiredFolders(ana)).single;
      expect((await contents.recover(ana, item.folder)).id, target.id);
      expect([await seen(ana, root), await seen(ana, target.id)], before);
    });

    test('recupera las que retiró una versión anterior', () async {
      final root = ana.tableroPrincipalId;
      final image = await own('foto_2.jpg');
      await addFolder(ana, root, 'Mis cosas', word: 'Oso', image: image);
      for (final name in ['Conversación', 'Mis cosas']) {
        await repository.eliminarPictograma((await tile(root, name)).id);
      }
      final order = await seen(ana, root);

      final items = await contents.retiredFolders(ana);
      expect(items.map((i) => i.folder.board.nombre), [
        'Conversación',
        'Mis cosas',
      ]);
      for (final item in items) {
        expect(item.folder.picture, isNull);
        expect((await contents.recover(ana, item.folder)).id, root);
      }
      // Su sitio se perdió: al final, sin mover nada.
      expect(await seen(ana, root), [...order, 'Conversación', 'Mis cosas']);
      final talk = await tile(root, 'Conversación');
      expect(talk.rutaImagenLocal, endsWith('.png'));
      expect(File(talk.rutaImagenLocal).existsSync(), isTrue);
      expect(await seen(ana, talk.abreTableroDestino.value!.id), hasLength(8));
      expect((await tile(root, 'Mis cosas')).rutaImagenLocal, image);
      expect(await contents.retiredFolders(ana), isEmpty);
    });

    test('una carpeta dentro de otra', () async {
      final root = ana.tableroPrincipalId;
      final outer = await addFolder(ana, root, 'Fuera');
      await addFolder(ana, outer.id, 'Caja');
      await addFolder(ana, outer.id, 'Bolsa');
      await contents.retire(ana, await tile(outer.id, 'Caja'));
      expect(await retired(ana), ['Caja']);
      await contents.retire(ana, await tile(root, 'Fuera'));
      // «Bolsa» sigue dentro de «Fuera»; «Caja» se retiró aparte.
      expect(await retired(ana), unorderedEquals(['Caja', 'Fuera']));

      final items = await contents.retiredFolders(ana);
      final box = items.firstWhere((i) => i.folder.board.nombre == 'Caja');
      final big = items.firstWhere((i) => i.folder.board.nombre == 'Fuera');
      expect(big.pictures, 3, reason: 'Dentro, Bolsa y lo de Bolsa');
      // El tablero de «Caja» también está retirado: va al principal.
      expect(box.folder.home, isNull);
      expect((await contents.recover(ana, box.folder)).id, root);
      expect((await contents.recover(ana, big.folder)).id, root);
      expect(await seen(ana, root), containsAll(['Caja', 'Fuera']));

      // Y si se vuelve a retirar, recuerda el sitio nuevo.
      await reload(ana);
      await contents.retire(ana, await tile(root, 'Caja'));
      final again = (await contents.retiredFolders(ana)).single;
      expect(again.folder.home!.id, root);
    });

    test('dos carpetas que se abren entre sí se pueden recuperar', () async {
      final first = await repository.crearTableroSecundario('Uno');
      final second = await repository.crearTableroSecundario('Dos');
      for (final (from, to) in [(first, second), (second, first)]) {
        await repository.guardarNuevoPictograma(
          tableroPadre: from,
          texto: 'Ir a ${to.nombre}',
          rutaImagenLocal: '',
          rutaAudioLocal: '',
          posicionIndice: 0,
          abreTableroDestino: to,
        );
      }
      final item = (await contents.retiredFolders(ana)).single;
      expect(item.pictures, 2);
      await contents.recover(ana, item.folder);
      expect(await contents.retiredFolders(ana), isEmpty);
      expect(
        (await repository.obtenerTablerosDelPerfil(ana)).map((b) => b.nombre),
        containsAll(['Uno', 'Dos']),
      );
    });

    test(
      'no enseña las de otro perfil; las de dueño desconocido, sí',
      () async {
        final leo = await repository.crearPerfil('Leo', null, null, true, '');
        await install(leo);
        await contents.retire(
          ana,
          await tile(ana.tableroPrincipalId, 'Necesidades'),
        );
        // Con una versión anterior a las preferencias por perfil.
        final lost = await repository.crearTableroSecundario('Perdida');
        await repository.guardarNuevoPictograma(
          tableroPadre: lost,
          texto: 'Algo',
          rutaImagenLocal: '',
          rutaAudioLocal: '',
          posicionIndice: 0,
        );
        expect(await retired(ana), ['Necesidades', 'Perdida']);
        expect(await retired(leo), ['Perdida']);
        final unknown = (await contents.retiredFolders(leo)).single;
        expect(unknown.folder.owner, isNull);
      },
    );

    test('borrar para siempre no deja restos ni toca lo demás', () async {
      final root = ana.tableroPrincipalId;
      final photo = await own('foto_3.jpg'), voice = await own('voz_3.m4a');
      final shared = await own('foto_4.jpg');
      final outer = await addFolder(ana, root, 'Fuera', image: photo);
      await addFolder(ana, outer.id, 'Caja', word: 'Coche', image: shared);
      await change(
        await tile(outer.id, 'Dentro'),
        (p) => p.rutaAudioLocal = voice,
      );
      await change(await tile(root, 'Agua'), (p) => p.rutaImagenLocal = shared);
      final word = await tile(outer.id, 'Dentro');
      await days.save(
        ana.id,
        const DayAgenda().addPlan(
          DayPlan(
            name: 'Casa',
            steps: [DayStep(text: 'Dentro', picture: word.id)],
          ),
        ),
      );
      await contents.retire(ana, await tile(root, 'Fuera'));
      final order = await seen(ana, root);
      final counts = [
        await repository.isar.tableros.count(),
        await repository.isar.pictogramas.count(),
      ];

      final item = (await contents.retiredFolders(ana)).single;
      await contents.deleteFolder(ana, item.folder);
      expect(await contents.retiredFolders(ana), isEmpty);
      expect(await seen(ana, root), order, reason: 'el hueco sigue');
      expect(
        [
          await repository.isar.tableros.count(),
          await repository.isar.pictogramas.count(),
        ],
        // Fuera y Caja; sus dos casillas, y las dos palabras.
        [counts[0] - 2, counts[1] - 4],
      );
      expect(File(photo).existsSync(), isFalse);
      expect(File(voice).existsSync(), isFalse);
      expect(File(shared).existsSync(), isTrue, reason: 'la usa Agua');
      final step = (await days.load(ana.id)).plans.single.steps.single;
      expect((step.text, step.picture), ('Dentro', null));
      final orders = (await settings.load(ana.id)).boardOrders;
      expect(orders.keys, isNot(contains(outer.id)));
      expect(orders[root]!.toSet(), hasLength(orders[root]!.length));
      await expectLater(
        contents.deleteFolder(ana, item.folder),
        throwsStateError,
      );
    });

    test(
      'borrar una carpeta conserva la que se retiró de su interior',
      () async {
        final root = ana.tableroPrincipalId;
        final outer = await addFolder(ana, root, 'Fuera');
        await addFolder(ana, outer.id, 'Caja', word: 'Coche');
        await contents.retire(ana, await tile(outer.id, 'Caja'));
        await contents.retire(ana, await tile(root, 'Fuera'));
        final big = (await contents.retiredFolders(
          ana,
        )).firstWhere((i) => i.folder.board.nombre == 'Fuera');
        await contents.deleteFolder(ana, big.folder);
        final box = (await contents.retiredFolders(ana)).single;
        expect(box.folder.board.nombre, 'Caja');
        expect(box.words, ['Coche']);
        expect((await contents.recover(ana, box.folder)).id, root);
      },
    );

    test('la copia deja su hueco y no la incluye', () async {
      final root = ana.tableroPrincipalId;
      await contents.retire(ana, await tile(root, 'Necesidades'));
      final backup = BackupService(
        repository,
        settingsStore: settings,
        dayStore: days,
        directory: folder,
        voices: () async => [],
      );
      final expected = await seen(ana, root);
      final copy = await backup.create();
      final restored = (await backup.restore(
        backup.read(copy.bytes),
      )).profiles.single;
      expect(await seen(restored, restored.tableroPrincipalId), expected);
      expect(await contents.retiredFolders(restored), isEmpty);
      expect(await retired(ana), ['Necesidades']);
    });
  });

  group('perfil', () {
    Future<List<FileSystemEntity>> left() async => [
      for (final name in ['profile_settings', 'day_plans', 'custom_media'])
        if (Directory('${folder.path}/$name') case final d when d.existsSync())
          ...d.listSync(),
    ];

    test('borrarlo quita todo lo suyo y nada de los demás', () async {
      final leo = await repository.crearPerfil('Leo', null, null, true, '');
      await install(leo);
      await days.save(leo.id, const DayAgenda().show(wholeDay: true));
      final leoRoot = leo.tableroPrincipalId;
      final both = await own('foto_5.jpg'), only = await own('foto_6.jpg');
      final voice = await own('voz_6.m4a');
      await change(
        await tile(leoRoot, 'Agua'),
        (p) => p.rutaImagenLocal = both,
      );
      final kept = [
        await seen(leo, leoRoot),
        await repository.isar.tableros.count() ~/ 2,
        await repository.isar.pictogramas.count() ~/ 2,
      ];

      final root = ana.tableroPrincipalId;
      await change(await tile(root, 'Agua'), (p) => p.rutaImagenLocal = both);
      await change(await tile(root, 'Yo'), (p) => p.rutaAudioLocal = voice);
      await addFolder(ana, root, 'Fuera', image: only);
      await contents.retire(ana, await tile(root, 'Fuera'));
      // Dos veces, para que también exista la versión anterior del archivo.
      await days.save(ana.id, const DayAgenda());
      await days.save(ana.id, const DayAgenda().show(wholeDay: true));

      final summary = await contents.summary(ana);
      expect(summary.boards, 4);
      expect(summary.pictures, 57);
      expect(summary.retiredFolders, 1);
      expect(summary.otherProfiles, 1);

      await contents.deleteProfile(ana);
      expect(sample.deleted, [ana.id]);
      expect((await repository.obtenerPerfiles()).single.id, leo.id);
      expect([
        await seen(leo, leoRoot),
        await repository.isar.tableros.count(),
        await repository.isar.pictogramas.count(),
      ], kept);
      expect(
        (await left()).map((f) => f.uri.pathSegments.last.split('.').first),
        everyElement(anyOf('${leo.id}', 'foto_5')),
      );
      expect(File(both).existsSync(), isTrue);
      expect((await days.load(leo.id)).wholeDay, isTrue);
      // Los símbolos incluidos se comparten y siguen ahí.
      expect((await tile(leoRoot, 'Yo')).rutaImagenLocal, isNotEmpty);
    });

    test(
      'al borrar el único perfil no queda nada, y el siguiente no hereda',
      () async {
        // Una carpeta de dueño desconocido solo puede ser suya.
        await repository.eliminarPictograma(
          (await tile(ana.tableroPrincipalId, 'Necesidades')).id,
        );
        await days.save(ana.id, const DayAgenda().show(wholeDay: true));
        await contents.deleteProfile(ana);
        expect(await repository.isar.tableros.count(), 0);
        expect(await repository.isar.pictogramas.count(), 0);
        expect(await left(), isEmpty);

        // Al reabrir, Isar vuelve a dar el mismo número.
        await repository.isar.close();
        repository = await openTestRepository(folder, 'contents');
        open();
        final leo = await repository.crearPerfil('Leo', null, null, true, '');
        expect(leo.id, ana.id);
        expect((await settings.load(leo.id)).boardOrders, isEmpty);
        expect((await days.load(leo.id)).wholeDay, isFalse);
        expect(await contents.retiredFolders(leo), isEmpty);
      },
    );

    test('si no se puede borrar la muestra de voz, no se borra nada', () async {
      sample.failure = PlatformException(code: 'X');
      await days.save(ana.id, const DayAgenda().show(wholeDay: true));
      final before = await seen(ana, ana.tableroPrincipalId);
      await expectLater(
        contents.deleteProfile(ana),
        throwsA(isA<PlatformException>()),
      );
      expect(await repository.obtenerPerfiles(), hasLength(1));
      expect(await seen(ana, ana.tableroPrincipalId), before);
      expect((await days.load(ana.id)).wholeDay, isTrue);
      sample.failure = MissingPluginException();
      await contents.deleteProfile(ana);
      expect(await repository.obtenerPerfiles(), isEmpty);
    });

    test('una copia guardada antes lo devuelve entero', () async {
      final backup = BackupService(
        repository,
        settingsStore: settings,
        dayStore: days,
        directory: folder,
        voices: () async => [],
      );
      final before = await seen(ana, ana.tableroPrincipalId);
      final copy = await backup.create();
      await contents.deleteProfile(ana);
      final back = (await backup.restore(
        backup.read(copy.bytes),
      )).profiles.single;
      expect(back.nombre, 'Ana');
      expect(await seen(back, back.tableroPrincipalId), before);
      // Y borrar el restaurado quita también las imágenes de la copia.
      await contents.deleteProfile(back);
      expect(
        Directory(
          '${folder.path}/restored_media',
        ).listSync(recursive: true).whereType<File>(),
        isEmpty,
      );
    });
  });
}
