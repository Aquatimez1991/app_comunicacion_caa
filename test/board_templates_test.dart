import 'dart:convert';
import 'dart:io';
import 'dart:ffi';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar/isar.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/config_app.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/resources/pictogram_pack.dart';
import 'package:app_comunicacion_caa/features/board_templates/application/board_template_installer.dart';
import 'package:app_comunicacion_caa/features/board_templates/data/default_board_catalog.dart';
import 'package:app_comunicacion_caa/features/board_templates/domain/board_template.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_words.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';

class BrokenPack extends PictogramPack {
  @override
  Future<String> install(String search) async =>
      throw StateError('Recurso ausente');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'todas las consultas tienen imagen decodificable y atribución',
    () async {
      final catalog =
          jsonDecode(
                await rootBundle.loadString('assets/pictograms/catalog.json'),
              )
              as Map;
      final paths = <String>{};
      final selections =
          jsonDecode(
                await rootBundle.loadString('assets/pictograms/selection.json'),
              )
              as Map;
      for (final entry in selections.entries) {
        expect(
          catalog[entry.key]['id'],
          entry.value['id'],
          reason: 'Selección revisada: ${entry.key}',
        );
      }
      for (final query in {
        for (final template in DefaultBoardCatalog.all) ...template.searches,
        for (final word in DayWords.all) word.search,
        for (final step in [
          DayWords.myDay,
          DayWords.now,
          DayWords.next,
          DayWords.done,
        ])
          step.symbol!,
      }) {
        expect(catalog.containsKey(query), isTrue, reason: query);
        final entry = catalog[query] as Map;
        expect(entry['license'], 'CC BY-NC-SA');
        expect(entry['source'], startsWith('https://arasaac.org/'));
        paths.add(entry['asset'] as String);
      }
      for (final path in paths) {
        final data = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(0), reason: path);
        frame.image.dispose();
        codec.dispose();
      }
    },
  );

  group('instalación con Isar real aislado', () {
    late Directory directory;
    late IsarRepository repository;
    late PerfilNino profile;
    late ProfileSettingsStore store;
    late BoardTemplateInstaller installer;
    setUpAll(() async {
      final config =
          jsonDecode(
                await File('.dart_tool/package_config.json').readAsString(),
              )
              as Map;
      final package = (config['packages'] as List).cast<Map>().firstWhere(
        (p) => p['name'] == 'isar_flutter_libs',
      );
      final root = Uri.parse('${package['rootUri']}/');
      final path = root
          .resolve(Platform.isWindows ? 'windows/isar.dll' : 'linux/libisar.so')
          .toFilePath();
      await Isar.initializeIsarCore(
        libraries: {Platform.isWindows ? Abi.windowsX64 : Abi.linuxX64: path},
      );
    });
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('tuki_isar_');
      repository = IsarRepository();
      repository.isar = await Isar.open(
        [TableroSchema, PictogramaSchema, ConfigAppSchema, PerfilNinoSchema],
        directory: directory.path,
        name: 'template_test',
        inspector: false,
      );
      profile = await repository.crearPerfil(
        'Ficticio',
        null,
        null,
        true,
        '#B0F2B6',
      );
      store = ProfileSettingsStore(directory: directory);
      installer = BoardTemplateInstaller(
        repository,
        settingsStore: store,
        pack: PictogramPack(directory: directory),
      );
    });
    tearDown(() async {
      await repository.isar.close(deleteFromDisk: true);
      await directory.delete(recursive: true);
    });
    test(
      'instalar dos veces no duplica y conserva símbolos, posiciones y otro perfil',
      () async {
        final root = (await repository.obtenerTablero(
          profile.tableroPrincipalId,
        ))!;
        await repository.guardarNuevoPictograma(
          tableroPadre: root,
          texto: 'Yo',
          rutaImagenLocal: '',
          rutaAudioLocal: '',
          posicionIndice: 0,
          colorFondoHex: '#FFF3B0',
        );
        final original = (await repository.obtenerPictogramasPorTablero(
          root.id,
        )).single;
        final other = await repository.crearPerfil(
          'Otro',
          null,
          null,
          false,
          '#FFFFFF',
        );
        final first = await installer.install(
          profile,
          DefaultBoardCatalog.everyday,
        );
        expect(first.added, DefaultBoardCatalog.everyday.total - 1);
        final before = await store.load(profile.id);
        expect(before.boardOrders[root.id]!.first, original.id);
        final second = await installer.install(
          profile,
          DefaultBoardCatalog.everyday,
        );
        expect(second.added, 0);
        final after = await store.load(profile.id);
        expect(after.boardOrders, before.boardOrders);
        final preserved = await repository.isar.pictogramas.get(original.id);
        expect(preserved!.rutaImagenLocal, '');
        expect(preserved.posicionIndice, 0);
        expect(
          await repository.obtenerPictogramasPorTablero(
            other.tableroPrincipalId,
          ),
          isEmpty,
        );
        expect(
          (await repository.obtenerTablerosDelPerfil(profile)).length,
          1 + DefaultBoardCatalog.everyday.categories.length,
        );
      },
    );
    test('un recurso ausente no instala datos parciales', () async {
      final broken = BoardTemplateInstaller(
        repository,
        pack: BrokenPack(),
        settingsStore: store,
      );
      await expectLater(
        broken.install(profile, DefaultBoardCatalog.essential),
        throwsStateError,
      );
      expect(
        await repository.obtenerPictogramasPorTablero(
          profile.tableroPrincipalId,
        ),
        isEmpty,
      );
      expect((await repository.obtenerTablerosDelPerfil(profile)).length, 1);
    });
    test(
      'una palabra existente con nombre de carpeta no se convierte ni reemplaza',
      () async {
        final root = (await repository.obtenerTablero(
          profile.tableroPrincipalId,
        ))!;
        await repository.guardarNuevoPictograma(
          tableroPadre: root,
          texto: 'Necesidades',
          rutaImagenLocal: '',
          rutaAudioLocal: '',
          posicionIndice: 0,
        );
        final result = await installer.install(
          profile,
          const BoardTemplate(
            id: 'conflict',
            title: 'Conflicto',
            description: '',
            core: [],
            categories: [DefaultBoardCatalog.needs],
          ),
        );
        expect(result.conflicts, ['Necesidades']);
        final picture = (await repository.obtenerPictogramasPorTablero(
          root.id,
        )).single;
        expect(picture.abreTableroDestino.value, isNull);
        expect(result.added, 0);
      },
    );
    test(
      'una carpeta corrupta que apunta a la raíz de otro perfil no la expone',
      () async {
        final other = await repository.crearPerfil(
          'Otro',
          null,
          null,
          false,
          '#FFFFFF',
        );
        final root = (await repository.obtenerTablero(
          profile.tableroPrincipalId,
        ))!;
        await repository.guardarNuevoPictograma(
          tableroPadre: root,
          texto: 'Enlace inválido',
          rutaImagenLocal: '',
          rutaAudioLocal: '',
          posicionIndice: 0,
          abreTableroDestino: await repository.obtenerTablero(
            other.tableroPrincipalId,
          ),
        );
        final reachable = await repository.obtenerTablerosDelPerfil(profile);
        expect(
          reachable.map((b) => b.id),
          isNot(contains(other.tableroPrincipalId)),
        );
      },
    );
    test(
      'también se excluyen subtableros enlazados desde otro perfil',
      () async {
        final other = await repository.crearPerfil(
          'Otro',
          null,
          null,
          false,
          '#FFFFFF',
        );
        final root = (await repository.obtenerTablero(
          profile.tableroPrincipalId,
        ))!;
        final otherRoot = (await repository.obtenerTablero(
          other.tableroPrincipalId,
        ))!;
        final foreignChild = await repository.crearTableroSecundario(
          'Privado de otro',
        );
        for (final parent in [root, otherRoot]) {
          await repository.guardarNuevoPictograma(
            tableroPadre: parent,
            texto: 'Enlace',
            rutaImagenLocal: '',
            rutaAudioLocal: '',
            posicionIndice: 0,
            abreTableroDestino: foreignChild,
          );
        }
        final reachable = await repository.obtenerTablerosDelPerfil(profile);
        expect(reachable.map((b) => b.id), isNot(contains(foreignChild.id)));
      },
    );
  });
}
