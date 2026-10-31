import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/features/communicator/application/board_order.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';

void main() {
  test(
    'captura el orden anterior y después conserva huecos y nuevas casillas al final',
    () {
      final water = picture(1, 'Agua', color: '#FFD1A9');
      final me = picture(2, 'Yo', color: '#FFF3B0');
      expect(preserveBoardOrder([water, me], null, legacy: true), [2, 1]);
      water.colorFondoHex = '#FFF3B0';
      expect(
        preserveBoardOrder([water, picture(3, 'Más')], [2, 1], legacy: true),
        [2, 1, 3],
      );
    },
  );

  test(
    'detener durante inicialización invalida la locución pendiente',
    () async {
      final ready = Completer<void>();
      final backend = FakeSpeech(initialization: ready);
      final audio = AudioService.testing(backend);
      final speaking = audio.playAudioFisico('', textoTTS: 'Anterior');
      final stop = audio.detenerOracion();
      ready.complete();
      await Future.wait([speaking, stop]);
      expect(backend.spoken, isEmpty);
      expect(audio.status, PlaybackStatus.idle);
      audio.dispose();
    },
  );

  test('una finalización obsoleta no apaga la nueva locución', () async {
    final backend = FakeSpeech();
    final audio = AudioService.testing(backend);
    await audio.playAudioFisico('', textoTTS: 'Uno');
    await audio.playAudioFisico('', textoTTS: 'Dos');
    backend.completions.first.complete();
    await Future<void>.delayed(Duration.zero);
    expect(audio.status, PlaybackStatus.playing);
    backend.completions.last.complete();
    await Future<void>.delayed(Duration.zero);
    expect(audio.status, PlaybackStatus.idle);
    audio.dispose();
  });

  test(
    'un idioma que falla no utiliza silenciosamente una voz anterior',
    () async {
      final backend = FakeSpeech();
      final audio = AudioService.testing(backend);
      await audio.setConfig(sampleProfile());
      backend.rejectConfiguration = true;
      await audio.setConfig(sampleProfile(), voiceLocale: 'es-XX');
      await audio.playAudioFisico('', textoTTS: 'Mensaje');
      expect(backend.spoken, isEmpty);
      expect(audio.status, PlaybackStatus.error);
      audio.dispose();
    },
  );

  group('preferencias', () {
    late Directory directory;
    late ProfileSettingsStore store;
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('tuki_settings_');
      store = ProfileSettingsStore(directory: directory);
    });
    tearDown(() async => directory.delete(recursive: true));
    test('separación entre perfiles y recuperación desde copia', () async {
      await store.save(
        1,
        const ProfileSettings(
          echoWords: false,
          boardOrders: {
            10: [3, 2, 1],
          },
        ),
      );
      await store.save(
        1,
        const ProfileSettings(
          mode: CommunicationMode.direct,
          boardOrders: {
            10: [3, 2, 1],
          },
        ),
      );
      expect((await store.load(2)).echoWords, isTrue);
      await File(
        '${directory.path}/profile_settings/1.json',
      ).writeAsString('{roto');
      final recovered = await store.load(1);
      expect(recovered.echoWords, isFalse);
      expect(recovered.boardOrders[10], [3, 2, 1]);
    });
  });

  group('comunicador', () {
    late Directory directory;
    late ProfileSettingsStore store;
    late FakeRepository repo;
    late FakeSpeech backend;
    late ComunicadorController controller;
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('tuki_controller_');
      store = ProfileSettingsStore(directory: directory);
      final root = Tablero()
        ..id = 10
        ..nombre = 'Inicio';
      final child = Tablero()
        ..id = 20
        ..nombre = 'Comida';
      final folder = picture(2, 'Comida')..abreTableroDestino.value = child;
      repo = FakeRepository(
        {10: root, 20: child},
        {
          10: [picture(1, 'Yo'), folder],
          20: [picture(3, 'Agua')],
        },
        [sampleProfile()],
      );
      backend = FakeSpeech();
      controller = ComunicadorController(
        repository: repo,
        profile: sampleProfile(),
        settingsStore: store,
        audio: AudioService.testing(backend),
      );
      await controller.initialize();
    });
    tearDown(() async {
      controller.dispose();
      await controller.audio.detenerOracion();
      controller.audio.dispose();
      await directory.delete(recursive: true);
    });
    test(
      'las carpetas navegan sin añadir palabras y conservan la frase al volver',
      () async {
        await controller.activate(repo.pictures[10]!.first);
        await controller.activate(repo.pictures[10]!.last);
        expect(controller.state.board!.id, 20);
        expect(controller.state.phrase.map((p) => p.texto), ['Yo']);
        await controller.activate(repo.pictures[20]!.first);
        await controller.goBack();
        expect(controller.state.phrase.map((p) => p.texto), ['Yo', 'Agua']);
        expect(backend.spoken, isNot(contains('Comida')));
      },
    );
    test(
      'limpiar, deshacer y pedir ayuda conservan repeticiones intencionales',
      () async {
        await controller.activate(repo.pictures[10]!.first);
        await controller.activate(repo.pictures[10]!.first);
        await controller.clear();
        expect(controller.state.phrase, isEmpty);
        controller.undo();
        expect(controller.state.phrase.length, 2);
        await controller.quick('Ayuda');
        await controller.toggleRest();
        expect(controller.state.resting, isTrue);
        expect(controller.state.phrase.length, 2);
        controller.removeLast();
        expect(controller.state.canUndo, isFalse);
      },
    );
    test('modo directo mantiene solo el último mensaje', () async {
      final prefs = await store.load(1);
      await store.save(1, prefs.copyWith(mode: CommunicationMode.direct));
      await controller.initialize();
      await controller.activate(repo.pictures[10]!.first);
      await controller.activate(repo.pictures[10]!.first);
      expect(controller.state.phrase.length, 1);
    });
    test(
      'las preferencias de volumen y velocidad llegan al motor del perfil',
      () async {
        final settings = await store.load(1);
        await store.save(1, settings.copyWith(voiceVolume: .3, speechRate: .7));
        await controller.initialize();
        await controller.activate(repo.pictures[10]!.first);
        expect(backend.configurations.last, (.3, .7));
      },
    );
    test(
      'un tablero ausente muestra recuperación sin recurrir al global',
      () async {
        repo.boards.remove(10);
        await controller.initialize();
        expect(controller.state.error, isNotNull);
        expect(controller.state.loading, isFalse);
      },
    );
    test(
      'volver de preferencias conserva el camino al tablero anterior',
      () async {
        await controller.activate(repo.pictures[10]!.last);
        await controller.initialize(keepBoard: true);
        expect(controller.state.board!.id, 20);
        expect(controller.state.canGoBack, isTrue);
        await controller.goBack();
        expect(controller.state.board!.id, 10);
      },
    );
  });
}
