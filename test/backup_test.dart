import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/resources/pictogram_pack.dart';
import 'package:app_comunicacion_caa/features/backup/application/backup_service.dart';
import 'package:app_comunicacion_caa/features/board_templates/application/board_template_installer.dart';
import 'package:app_comunicacion_caa/features/board_templates/data/default_board_catalog.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/features/communicator/application/board_order.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/isar.dart';

class FailingStore extends ProfileSettingsStore {
  int saves = 0;
  FailingStore({super.directory});
  @override
  Future<void> save(int profileId, ProfileSettings settings) => ++saves == 2
      ? Future.error(StateError('Sin espacio'))
      : super.save(profileId, settings);
}

/// Lo que ve el niño, sin IDs ni rutas: etiqueta, color, imagen y carpeta, en orden.
Future<Map<String, List<Object?>>> visible(
  IsarRepository repository,
  ProfileSettingsStore store,
  PerfilNino profile,
) async {
  final settings = await store.load(profile.id);
  final result = <String, List<Object?>>{};
  for (final board in await repository.obtenerTablerosDelPerfil(profile)) {
    final pictures = await repository.obtenerPictogramasPorTablero(board.id);
    final byId = {for (final p in pictures) p.id: p};
    final order = preserveBoardOrder(
      pictures,
      settings.boardOrders[board.id],
      legacy: settings.legacyLayout,
    );
    result[board.nombre] = [
      for (final id in order)
        if (byId[id] case final p?)
          [
            p.texto,
            p.colorFondoHex,
            p.posicionIndice,
            p.rutaImagenLocal.isEmpty
                ? null
                : base64Encode(await File(p.rutaImagenLocal).readAsBytes()),
            p.rutaAudioLocal.isEmpty
                ? null
                : base64Encode(await File(p.rutaAudioLocal).readAsBytes()),
            p.abreTableroDestino.value?.nombre,
          ]
        else
          null,
    ];
  }
  return result;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory oldTablet, newTablet;
  late IsarRepository source, target;
  late ProfileSettingsStore sourceStore, targetStore;
  late DayStore sourceDays, targetDays;
  late PerfilNino ana;
  late BackupService exporter, importer;

  setUpAll(initializeTestIsar);
  setUp(() async {
    oldTablet = await Directory.systemTemp.createTemp('tuki_old_');
    newTablet = await Directory.systemTemp.createTemp('tuki_new_');
    source = await openTestRepository(oldTablet, 'old');
    target = await openTestRepository(newTablet, 'new');
    sourceStore = ProfileSettingsStore(directory: oldTablet);
    targetStore = ProfileSettingsStore(directory: newTablet);
    sourceDays = DayStore(directory: oldTablet);
    targetDays = DayStore(directory: newTablet);
    exporter = BackupService(
      source,
      settingsStore: sourceStore,
      dayStore: sourceDays,
      directory: oldTablet,
    );
    importer = BackupService(
      target,
      settingsStore: targetStore,
      dayStore: targetDays,
      directory: newTablet,
      voices: () async => [],
    );
    ana = await source.crearPerfil('Ana', 'Pan', null, false, '#A9DDF9');
    await BoardTemplateInstaller(
      source,
      settingsStore: sourceStore,
      pack: PictogramPack(directory: oldTablet),
    ).install(ana, DefaultBoardCatalog.essential);
  });
  tearDown(() async {
    await source.isar.close(deleteFromDisk: true);
    await target.isar.close(deleteFromDisk: true);
    await oldTablet.delete(recursive: true);
    await newTablet.delete(recursive: true);
  });

  Future<List<int>> counts() async => [
    await target.isar.perfilNinos.count(),
    await target.isar.tableros.count(),
    await target.isar.pictogramas.count(),
  ];
  Matcher failsWith(String text) => throwsA(
    isA<BackupException>().having((e) => e.message, 'message', contains(text)),
  );

  test(
    'una tablet nueva recupera tableros, huecos, medios y preferencias',
    () async {
      final root = await source.obtenerPictogramasPorTablero(
        ana.tableroPrincipalId,
      );
      // Hueco en medio, dos casillas intercambiadas y un audio propio.
      await source.eliminarPictograma(root[3].id);
      final audio = File('${oldTablet.path}/voz.mp3');
      await audio.writeAsBytes([1, 2, 3, 4]);
      await source.isar.writeTxn(
        () => source.isar.pictogramas.put(root[0]..rutaAudioLocal = audio.path),
      );
      final settings = await sourceStore.load(ana.id);
      final order = [...settings.boardOrders[ana.tableroPrincipalId]!];
      order.insert(0, order.removeAt(1));
      await sourceStore.save(
        ana.id,
        settings.copyWith(
          mode: CommunicationMode.direct,
          lockOnBoard: false,
          landscapeColumns: 7,
          labelSize: 24,
          boardOrders: {...settings.boardOrders, ana.tableroPrincipalId: order},
        ),
      );
      final second = await source.crearPerfil(
        'Leo',
        null,
        null,
        true,
        '#B0F2B6',
      );
      final before = await visible(source, sourceStore, ana);

      final copy = await exporter.create();
      expect(copy.profiles, 2);
      expect(copy.withoutImage, 0);
      // La tablet vieja se pierde: nada de la restauración puede depender de ella.
      await Directory(
        '${oldTablet.path}/arasaac_media',
      ).delete(recursive: true);
      await audio.delete();
      final result = await importer.restore(importer.read(copy.bytes));

      expect(result.profiles.map((p) => p.nombre), ['Ana', second.nombre]);
      final restored = result.profiles.first;
      expect(await visible(target, targetStore, restored), before);
      expect(before['Principal de Ana']![3], isNull);
      expect(before.length, 4, reason: 'raíz y tres carpetas');
      expect(restored.comidaFavorita, 'Pan');
      expect(restored.vozFemenina, isFalse);
      expect(restored.avatarHexColor, '#A9DDF9');
      final after = await targetStore.load(restored.id);
      expect(after.mode, CommunicationMode.direct);
      expect(after.lockOnBoard, isFalse);
      expect(after.landscapeColumns, 7);
      expect(after.labelSize, 24);
      expect((await target.obtenerConfigApp()).isFirstRun, isFalse);
    },
  );

  test('un símbolo nuevo no ocupa los huecos restaurados', () async {
    final root = await source.obtenerPictogramasPorTablero(
      ana.tableroPrincipalId,
    );
    await source.eliminarPictograma(root[2].id);
    final copy = await exporter.create();
    final profile = (await importer.restore(
      importer.read(copy.bytes),
    )).profiles.single;
    final board = (await target.obtenerTablero(profile.tableroPrincipalId))!;
    await target.guardarNuevoPictograma(
      tableroPadre: board,
      texto: 'Nuevo',
      rutaImagenLocal: '',
      rutaAudioLocal: '',
      posicionIndice: 99,
    );
    final cells = (await visible(target, targetStore, profile))[board.nombre]!;
    expect(cells[2], isNull);
    expect((cells.last as List).first, 'Nuevo');
  });

  test('restaurar dos veces añade perfiles y no toca el existente', () async {
    final copy = await exporter.create();
    final first = (await importer.restore(
      importer.read(copy.bytes),
    )).profiles.single;
    final before = await visible(target, targetStore, first);
    final names = [
      for (var n = 0; n < 2; n++)
        (await importer.restore(
          importer.read(copy.bytes),
        )).profiles.single.nombre,
    ];
    expect(names, ['Ana (copia)', 'Ana (copia 2)']);
    expect(await visible(target, targetStore, first), before);
  });

  test('la voz elegida se conserva solo si existe en el dispositivo', () async {
    final settings = await sourceStore.load(ana.id);
    await sourceStore.save(
      ana.id,
      settings.copyWith(voiceName: 'es-voz', voiceLocale: 'es-MX'),
    );
    final contents = importer.read((await exporter.create()).bytes);
    final missing = await importer.restore(contents);
    expect(missing.voiceReset, ['Ana']);
    expect(
      (await targetStore.load(missing.profiles.single.id)).voiceName,
      isNull,
    );
    final present = await BackupService(
      target,
      settingsStore: targetStore,
      dayStore: targetDays,
      directory: newTablet,
      voices: () async => [
        {'name': 'es-voz', 'locale': 'es-MX'},
      ],
    ).restore(contents);
    expect(present.voiceReset, isEmpty);
    expect(
      (await targetStore.load(present.profiles.single.id)).voiceName,
      'es-voz',
    );
  });

  test('una imagen que ya faltaba se informa y no impide la copia', () async {
    final picture = (await source.obtenerPictogramasPorTablero(
      ana.tableroPrincipalId,
    )).first;
    await File(picture.rutaImagenLocal).delete();
    final copy = await exporter.create();
    expect(copy.withoutImage, greaterThan(0));
    final result = await importer.restore(importer.read(copy.bytes));
    expect(result.profiles, hasLength(1));
  });

  test(
    'archivos ajenos, dañados o más nuevos se rechazan sin escribir',
    () async {
      final bytes = (await exporter.create()).bytes;
      Uint8List rewrite(void Function(Map<String, dynamic>) change) {
        final archive = ZipDecoder().decodeBytes(bytes);
        final json =
            jsonDecode(utf8.decode(archive.find('copia.json')!.readBytes()!))
                as Map<String, dynamic>;
        change(json);
        archive.add(ArchiveFile.string('copia.json', jsonEncode(json)));
        return ZipEncoder().encodeBytes(archive);
      }

      expect(() => importer.read(Uint8List(0)), failsWith('dañado'));
      expect(
        () => importer.read(Uint8List.fromList(utf8.encode('hola'))),
        failsWith('dañado'),
      );
      expect(
        () => importer.read(Uint8List.sublistView(bytes, 0, bytes.length ~/ 2)),
        failsWith('dañado'),
      );
      // Un solo byte alterado dentro de la primera imagen.
      final flipped = Uint8List.fromList(bytes);
      flipped[400] ^= 255;
      expect(() => importer.read(flipped), failsWith('dañado'));
      expect(
        () => importer.read(rewrite((j) => j['format'] = 'otra')),
        failsWith('dañado'),
      );
      expect(
        () => importer.read(rewrite((j) => j['version'] = 2)),
        failsWith('más nueva'),
      );
      expect(
        () => importer.read(
          rewrite(
            (j) => j['profiles'][0]['boards'][0]['pictures'][0]['opens'] = 99,
          ),
        ),
        failsWith('dañado'),
      );
      expect(
        () => importer.read(
          rewrite(
            (j) => j['profiles'][0]['boards'][0]['pictures'][0]['image'] =
                '../fuera.png',
          ),
        ),
        failsWith('dañado'),
      );
      expect(await counts(), [0, 0, 0]);
    },
  );

  test('un fallo a mitad de la restauración no deja nada a medias', () async {
    await source.crearPerfil('Leo', null, null, true, '#B0F2B6');
    final existing = await target.crearPerfil(
      'Eva',
      null,
      null,
      true,
      '#B0F2B6',
    );
    final before = await counts();
    final contents = importer.read((await exporter.create()).bytes);
    final failing = BackupService(
      target,
      settingsStore: FailingStore(directory: newTablet),
      dayStore: targetDays,
      directory: newTablet,
      voices: () async => [],
    );
    await expectLater(failing.restore(contents), failsWith('no cambiaron'));
    expect(await counts(), before);
    expect((await target.obtenerPerfiles()).single.id, existing.id);
    expect(
      await Directory('${newTablet.path}/restored_media').list().toList(),
      isEmpty,
    );
    expect(
      await Directory('${newTablet.path}/profile_settings').list().toList(),
      isEmpty,
    );
  });

  test(
    '«Mi día» vuelve unido a los pictogramas nuevos, sin lo de hoy',
    () async {
      // Con otro perfil ya creado, los números de los pictogramas cambian.
      final other = await target.crearPerfil(
        'Eva',
        null,
        null,
        true,
        '#B0F2B6',
      );
      await BoardTemplateInstaller(
        target,
        settingsStore: targetStore,
        pack: PictogramPack(directory: newTablet),
      ).install(other, DefaultBoardCatalog.essential);
      final date = DateTime(2026, 3, 4);
      final word = (await source.obtenerPictogramasPorTablero(
        ana.tableroPrincipalId,
      )).firstWhere((p) => p.abreTableroDestino.value == null);
      var agenda = const DayAgenda(wholeDay: true).addPlan(
        DayPlan(
          name: 'Día de colegio',
          weekdays: const {1, 3},
          steps: [
            const DayStep(text: 'Desayunar', symbol: 'Desayunar'),
            DayStep(text: word.texto, picture: word.id),
            const DayStep(text: 'Ya no está', picture: 987654),
          ],
        ),
      );
      agenda = agenda.finish(date);
      await sourceDays.save(ana.id, agenda);

      final result = await importer.restore(
        importer.read((await exporter.create()).bytes),
      );
      final profile = result.profiles.single;
      final restored = await targetDays.load(profile.id);
      expect(restored.wholeDay, isTrue);
      expect(restored.plans.single.name, 'Día de colegio');
      expect(restored.plans.single.weekdays, {1, 3});
      final [breakfast, linked, lost] = restored.plans.single.steps;
      expect((breakfast.symbol, breakfast.picture), ('Desayunar', null));
      expect(linked.picture, isNot(word.id));
      expect(
        (await target.isar.pictogramas.get(linked.picture!))!.texto,
        word.texto,
      );
      expect((lost.text, lost.picture), ('Ya no está', null));
      expect(restored.day(date).current!.step.text, 'Desayunar');
      // Lo que se añada después no repite números.
      final ids = restored
          .addSteps(restored.plans.single.id, [const DayStep(text: 'Nuevo')])
          .plans
          .single
          .steps
          .map((s) => s.id);
      expect(ids.toSet(), hasLength(4));
      expect((await targetDays.load(other.id)).plans, isEmpty);
    },
  );

  test('una copia sin «Mi día» sirve, y una con enlaces falsos no', () async {
    await sourceDays.save(
      ana.id,
      const DayAgenda().addPlan(
        const DayPlan(
          name: 'Día',
          steps: [DayStep(text: 'Pan')],
        ),
      ),
    );
    final bytes = (await exporter.create()).bytes;
    Map manifest() =>
        jsonDecode(
              utf8.decode(
                ZipDecoder()
                    .decodeBytes(bytes)
                    .find('copia.json')!
                    .readBytes()!,
              ),
            )
            as Map;
    Uint8List pack(Map json) {
      final archive = Archive()
        ..add(ArchiveFile.string('copia.json', jsonEncode(json)));
      for (final file in ZipDecoder().decodeBytes(bytes)) {
        if (file.name != 'copia.json') {
          archive.add(ArchiveFile.bytes(file.name, file.readBytes()!));
        }
      }
      return ZipEncoder().encodeBytes(archive);
    }

    final old = manifest();
    (old['profiles'] as List).first.remove('day');
    expect(old['version'], 1);
    final result = await importer.restore(importer.read(pack(old)));
    expect((await targetDays.load(result.profiles.single.id)).plans, isEmpty);
    for (final place in [
      [99, 0],
      [0, 9999],
      [0],
      7,
    ]) {
      final wrong = manifest();
      wrong['profiles'][0]['day']['plans'][0]['steps'][0]['picture'] = place;
      expect(() => importer.read(pack(wrong)), failsWith('dañado'));
    }
  });

  test('unos días ilegibles no impiden hacer la copia', () async {
    final file = File('${oldTablet.path}/day_plans/${ana.id}.json');
    await file.create(recursive: true);
    await file.writeAsString('{');
    expect(
      importer.read((await exporter.create()).bytes).profiles,
      hasLength(1),
    );
  });

  test('sin perfiles no se crea una copia vacía', () {
    expect(importer.create(), failsWith('no hay perfiles'));
  });
}
