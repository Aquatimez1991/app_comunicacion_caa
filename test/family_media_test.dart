import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/database/isar_repository.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/media/custom_media.dart';
import 'package:app_comunicacion_caa/core/media/photo_picker.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/screens/pictogram_editor_screen.dart';
import 'package:app_comunicacion_caa/features/backup/application/backup_service.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/features/family_voice/family_voice_dialog.dart';
import 'package:app_comunicacion_caa/features/family_voice/voice_recorder.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/shared/models/family_voice.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';
import 'support/isar.dart';

/// Foto apaisada: izquierda roja, derecha azul, con ubicación y giro de cámara.
Uint8List cameraPhoto({int orientation = 6}) {
  final photo = img.Image(width: 1200, height: 900);
  for (final pixel in photo) {
    pixel.x < 600 ? pixel.setRgb(220, 0, 0) : pixel.setRgb(0, 0, 220);
  }
  photo.exif.imageIfd
    ..orientation = orientation
    ..make = 'CamaraDePrueba';
  photo.exif.gpsIfd.setGpsLocation(latitude: 40.4168, longitude: -3.7038);
  return img.encodeJpg(photo);
}

class FakePhotos implements PhotoPicker {
  Uint8List? next, lost;
  bool fails = false;
  FakePhotos({this.next, this.lost});
  @override
  Future<Uint8List?> pick({required bool camera}) async =>
      fails ? throw PlatformException(code: 'no_available_camera') : next;
  @override
  Future<Uint8List?> recover() async => lost;
}

class FakeRecorder implements VoiceRecorder {
  final List<String> calls = [];
  String? startError, stopError;
  @override
  Future<void> start() async {
    calls.add('start');
    if (startError != null) {
      throw PlatformException(code: 'X', message: startError);
    }
  }

  @override
  Future<String> stop() async {
    calls.add('stop');
    if (stopError != null) {
      throw PlatformException(code: 'X', message: stopError);
    }
    return '/cache/take.m4a';
  }

  @override
  Future<void> cancel() async => calls.add('cancel');
}

Future<void> tick() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('preparar fotos', () {
    test('endereza, reduce y elimina la ubicación', () {
      final original = cameraPhoto();
      expect(img.decodeJpg(original)!.exif.gpsIfd.isEmpty, isFalse);
      expect(String.fromCharCodes(original), contains('CamaraDePrueba'));

      final bytes = preparePhoto(original)!;
      final photo = img.decodeJpg(bytes)!;
      expect((photo.width, photo.height), (600, 800));
      expect(photo.exif.isEmpty, isTrue);
      expect(String.fromCharCodes(bytes), isNot(contains('Exif')));
      expect(String.fromCharCodes(bytes), isNot(contains('CamaraDePrueba')));
      // Girada 90° a la derecha, la mitad izquierda queda arriba.
      expect(photo.getPixel(300, 100).r, greaterThan(200));
      expect(photo.getPixel(300, 700).b, greaterThan(200));
    });
    test(
      'una imagen pequeña conserva su tamaño y lo transparente es blanco',
      () {
        final drawing = img.Image(width: 40, height: 20, numChannels: 4);
        final photo = img.decodeJpg(preparePhoto(img.encodePng(drawing))!)!;
        expect((photo.width, photo.height), (40, 20));
        expect(photo.getPixel(20, 10).r, greaterThan(250));
      },
    );
    test('rechaza un archivo que no es una imagen', () {
      expect(preparePhoto(Uint8List.fromList(List.filled(200, 65))), isNull);
    });
  });

  group('voz familiar', () {
    late FakeSpeech speech;
    late AudioService audio;
    setUp(() => audio = AudioService.testing(speech = FakeSpeech()));
    tearDown(() => audio.dispose());

    test(
      'la frase alterna grabaciones y voz del dispositivo en orden',
      () async {
        await audio.reproducirOracion([
          (text: 'Yo', recording: null),
          (text: 'quiero', recording: null),
          (text: 'agua', recording: 'a.m4a'),
          (text: 'por favor', recording: null),
        ]);
        expect(speech.spoken, ['Yo quiero']);
        speech.completions.last.complete();
        await tick();
        expect(speech.spoken.last, '▶ a.m4a');
        expect(audio.status, PlaybackStatus.playing);
        speech.completions.last.complete();
        await tick();
        expect(speech.spoken.last, 'por favor');
        speech.completions.last.complete();
        await tick();
        expect(audio.status, PlaybackStatus.idle);
      },
    );
    test('detener impide que siga el resto de la frase', () async {
      await audio.reproducirOracion([
        (text: 'agua', recording: 'a.m4a'),
        (text: 'fría', recording: null),
      ]);
      await audio.detenerOracion();
      speech.completions.last.complete();
      await tick();
      expect(speech.spoken, ['▶ a.m4a']);
      expect(audio.status, PlaybackStatus.idle);
    });
    test('una grabación dañada se dice con la voz del dispositivo', () async {
      speech.brokenFiles.add('a.m4a');
      await audio.playAudioFisico('a.m4a', textoTTS: 'agua');
      await tick();
      expect(speech.spoken, ['agua']);
    });
    test('una grabación suena aunque falte la voz del dispositivo', () async {
      speech.rejectConfiguration = true;
      await audio.setConfig(sampleProfile());
      await audio.playAudioFisico('a.m4a', textoTTS: 'agua');
      expect(speech.spoken, ['▶ a.m4a']);
      expect(audio.status, PlaybackStatus.playing);
    });
    test('el tablero, la frase y el apoyo rápido usan la misma voz', () async {
      final folder = await Directory.systemTemp.createTemp('tuki_voice_');
      final help = picture(1, 'Ayuda')..rutaAudioLocal = '/x/voz.m4a';
      final old = picture(2, 'Pan')..rutaAudioLocal = '/x/arasaac_2.mp3';
      final repository = FakeRepository(
        {
          10: Tablero()
            ..id = 10
            ..nombre = 'Inicio',
        },
        {
          10: [help, old],
        },
        [sampleProfile()],
      );
      final controller = ComunicadorController(
        repository: repository,
        profile: sampleProfile(),
        settingsStore: ProfileSettingsStore(directory: folder),
        audio: audio,
      );
      await controller.initialize();
      await controller.activate(help);
      // La locución antigua de ARASAAC nunca sonó y no debe empezar a sonar.
      await controller.activate(old);
      await controller.quick('Ayuda');
      expect(speech.spoken, ['▶ /x/voz.m4a', 'Pan', '▶ /x/voz.m4a']);

      // El adulto retira la grabación: la frase ya escrita se actualiza.
      repository.pictures[10] = [picture(1, 'Ayuda'), old];
      await controller.initialize(keepBoard: true);
      await controller.speak();
      expect(speech.spoken.last, 'Ayuda Pan');
      controller.dispose();
      await folder.delete(recursive: true);
    });
  });

  group('archivos', () {
    late Directory folder;
    late IsarRepository repository;
    late CustomMedia media;
    late PerfilNino ana;
    late Tablero board;
    setUpAll(initializeTestIsar);
    setUp(() async {
      folder = await Directory.systemTemp.createTemp('tuki_media_');
      repository = await openTestRepository(folder, 'media');
      media = CustomMedia(repository, directory: folder);
      ana = await repository.crearPerfil('Ana', null, null, true, '#A9DDF9');
      board = (await repository.obtenerTablero(ana.tableroPrincipalId))!;
    });
    tearDown(() async {
      await repository.isar.close(deleteFromDisk: true);
      await folder.delete(recursive: true);
    });
    Future<Pictograma> add(
      String text, {
      String image = '',
      String audio = '',
    }) async {
      await repository.guardarNuevoPictograma(
        tableroPadre: board,
        texto: text,
        rutaImagenLocal: image,
        rutaAudioLocal: audio,
        posicionIndice: 0,
      );
      final all = await repository.obtenerPictogramasPorTablero(board.id);
      return all.firstWhere((p) => p.texto == text);
    }

    Future<String> file(
      String name, [
      List<int> bytes = const [1, 2, 3],
    ]) async {
      final target = File('${folder.path}/$name');
      await target.parent.create(recursive: true);
      await target.writeAsBytes(bytes);
      return target.path;
    }

    int stored() {
      final own = Directory('${folder.path}/custom_media');
      return own.existsSync() ? own.listSync().length : 0;
    }

    test('sustituir y retirar una voz no deja archivos atrás', () async {
      final water = await add('Agua');
      final take = await file('take.m4a');
      await media.setVoice(water, take);
      final first = (await repository.isar.pictogramas.get(water.id))!;
      expect(first.familyVoice, isNotNull);
      expect(File(first.familyVoice!).readAsBytesSync(), [1, 2, 3]);
      await media.setVoice(water, take);
      expect(File(first.familyVoice!).existsSync(), isFalse);
      expect(stored(), 1);
      await media.setVoice(water, null);
      expect(
        (await repository.isar.pictogramas.get(water.id))!.familyVoice,
        isNull,
      );
      expect(stored(), 0);
    });
    test('si no se puede guardar, no queda una copia suelta', () async {
      final water = await add('Agua');
      final take = await file('take.m4a');
      await repository.eliminarPictograma(water.id);
      await expectLater(media.setVoice(water, take), throwsStateError);
      expect(stored(), 0);
    });
    test('no borra archivos compartidos ni símbolos de ARASAAC', () async {
      final shared = await file('restored_media/1/0.jpg');
      final symbol = await file('arasaac_media/arasaac_1.png');
      final first = await add('Uno', image: shared);
      await add('Dos', image: shared);
      final third = await add('Tres', image: symbol);
      await repository.eliminarPictograma(first.id);
      await repository.eliminarPictograma(third.id);
      await media.deleteUnused([shared, symbol, '']);
      expect(File(shared).existsSync(), isTrue);
      expect(File(symbol).existsSync(), isTrue);
      await repository.eliminarPictograma(
        (await repository.obtenerPictogramasPorTablero(board.id)).single.id,
      );
      await media.deleteUnused([shared]);
      expect(File(shared).existsSync(), isFalse);
    });
    test(
      'la copia recupera la foto y la voz, y no activa locuciones antiguas',
      () async {
        final photo = preparePhoto(cameraPhoto())!;
        final water = await add('Agua', image: await media.savePhoto(photo));
        await media.setVoice(water, await file('take.m4a', [7, 8, 9]));
        await add('Pan', audio: await file('arasaac_media/arasaac_2.mp3'));
        final store = ProfileSettingsStore(directory: folder);
        final service = BackupService(
          repository,
          settingsStore: store,
          dayStore: DayStore(directory: folder),
          directory: folder,
          voices: () async => [],
        );
        final result = await service.restore(
          service.read((await service.create()).bytes),
        );
        final restored = await repository.obtenerPictogramasPorTablero(
          result.profiles.single.tableroPrincipalId,
        );
        final byText = {for (final p in restored) p.texto: p};
        expect(File(byText['Agua']!.rutaImagenLocal).readAsBytesSync(), photo);
        expect(File(byText['Agua']!.familyVoice!).readAsBytesSync(), [7, 8, 9]);
        expect(byText['Pan']!.rutaAudioLocal, endsWith('.mp3'));
        expect(byText['Pan']!.familyVoice, isNull);
      },
    );

    testWidgets('el editor guarda una foto propia y borra la que sustituye', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> settle(bool Function() done) async {
        for (var i = 0; i < 100 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(
          done(),
          isTrue,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((t) => t.data)
              .join(' | '),
        );
      }

      final photo = preparePhoto(cameraPhoto())!;
      final photos = FakePhotos(next: photo, lost: photo);
      Object? closed;
      Future<void> open([Pictograma? picture]) async {
        closed = null;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async => closed = await Navigator.push(
                  context,
                  MaterialPageRoute<bool>(
                    builder: (_) => PictogramEditorScreen(
                      repository: repository,
                      profile: ana,
                      boards: [board],
                      initialBoard: board,
                      picture: picture,
                      photos: photos,
                      media: media,
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
      }

      Future<List<Pictograma>> pictures() async => (await tester.runAsync(
        () => repository.obtenerPictogramasPorTablero(board.id),
      ))!;

      await open();
      await tester.tap(find.text('Guardar pictograma'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('elige su símbolo o una foto'),
        findsOneWidget,
      );

      photos.fails = true;
      await tester.tap(find.text('Tomar foto'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No se pudo usar la cámara'), findsOneWidget);
      expect(find.bySemanticsLabel('Foto que se guardará'), findsNothing);

      // La foto recuperada se ofrece; nunca se aplica sola.
      await tester.tap(find.text('Usar la foto que quedó sin guardar'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Foto que se guardará'), findsOneWidget);
      expect(find.text('Usar la foto que quedó sin guardar'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Mi abuela');
      await tester.tap(find.text('Guardar pictograma'));
      await settle(() => closed == true);
      final saved = (await pictures()).single;
      expect(saved.texto, 'Mi abuela');
      expect(File(saved.rutaImagenLocal).readAsBytesSync(), photo);

      photos.fails = false;
      photos.lost = null;
      await open(saved);
      await tester.tap(find.text('Elegir foto'));
      await tester.pumpAndSettle();
      final before = saved.rutaImagenLocal;
      await tester.tap(find.text('Guardar pictograma'));
      await settle(() => closed == true);
      final replaced = (await pictures()).single;
      expect(replaced.rutaImagenLocal, isNot(before));
      expect(File(replaced.rutaImagenLocal).existsSync(), isTrue);
      expect(File(before).existsSync(), isFalse);
      expect(stored(), 1);

      // Una carpeta nueva crea y enlaza su propio tablero.
      await open();
      await tester.enterText(find.byType(TextField).first, 'Familia');
      await tester.tap(find.text('Abre una carpeta'));
      await tester.tap(find.text('Elegir foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar pictograma'));
      await settle(() => closed == true);
      final folder = (await pictures()).last;
      expect(folder.texto, 'Familia');
      expect(folder.abreTableroDestino.value?.nombre, 'Familia');
      expect(folder.posicionIndice, 1);
    });
  });

  group('diálogo de voz', () {
    late FakeRecorder recorder;
    late FakeSpeech speech;
    late AudioService audio;
    late List<String?> saved;
    late bool saveFails;
    Object? closed;
    setUp(() {
      recorder = FakeRecorder();
      saved = [];
      saveFails = false;
      closed = null;
    });
    Future<void> open(WidgetTester tester, {String? current}) async {
      // Dentro de la prueba: comparte su reloj simulado.
      audio = AudioService.testing(speech = FakeSpeech());
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => closed = await showDialog<bool>(
                context: context,
                builder: (_) => FamilyVoiceDialog(
                  text: 'Agua',
                  current: current,
                  recorder: recorder,
                  audio: audio,
                  onSave: (take) async {
                    if (saveFails) throw const FileSystemException('Lleno');
                    saved.add(take);
                  },
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
    }

    bool enabled(WidgetTester tester, String label) => tester
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(label),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .enabled;

    testWidgets('graba, escucha y guarda; un fallo conserva la toma', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Ahora suena la voz del dispositivo.'), findsOneWidget);
      expect(enabled(tester, 'Guardar'), isFalse);
      await tester.tap(find.text('Grabar'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Grabando: 2 de 10 segundos'), findsOneWidget);
      expect(enabled(tester, 'Guardar'), isFalse);
      await tester.tap(find.text('Terminar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(speech.spoken, ['▶ /cache/take.m4a']);

      saveFails = true;
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No se pudo completar'), findsOneWidget);
      expect(recorder.calls, ['start', 'stop']);
      saveFails = false;
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(saved, ['/cache/take.m4a']);
      expect(closed, isTrue);
      expect(recorder.calls.last, 'cancel');
    });
    testWidgets('se detiene sola al llegar al máximo', (tester) async {
      await open(tester);
      await tester.tap(find.text('Grabar'));
      await tester.pump();
      await tester.pump(maxFamilyVoice);
      await tester.pumpAndSettle();
      expect(recorder.calls, ['start', 'stop']);
      expect(find.textContaining('Grabación lista'), findsOneWidget);
    });
    testWidgets('explica el permiso denegado y una toma demasiado corta', (
      tester,
    ) async {
      recorder.startError = 'No se autorizó el micrófono.';
      await open(tester);
      await tester.tap(find.text('Grabar'));
      await tester.pumpAndSettle();
      expect(find.text('No se autorizó el micrófono.'), findsOneWidget);
      recorder
        ..startError = null
        ..stopError = 'Quedó demasiado corta.';
      await tester.tap(find.text('Grabar'));
      await tester.pump();
      await tester.tap(find.text('Terminar'));
      await tester.pumpAndSettle();
      expect(find.text('Quedó demasiado corta.'), findsOneWidget);
      expect(enabled(tester, 'Guardar'), isFalse);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(closed, isFalse);
      expect(saved, isEmpty);
    });
    testWidgets('salir de la aplicación descarta la grabación en curso', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Grabar'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(recorder.calls, ['start', 'cancel']);
      expect(find.textContaining('se interrumpió'), findsOneWidget);
      expect(enabled(tester, 'Guardar'), isFalse);
    });
    testWidgets('volver a la voz del dispositivo requiere guardar', (
      tester,
    ) async {
      await open(tester, current: '/x/voz.m4a');
      expect(find.text('Ahora suena una voz grabada.'), findsOneWidget);
      await tester.tap(find.text('Usar la voz del dispositivo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('se borrará la grabación'), findsOneWidget);
      expect(find.text('Escuchar'), findsNothing);
      expect(saved, isEmpty);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(saved, [null]);
    });
  });
}
