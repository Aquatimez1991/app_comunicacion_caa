import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/security/board_lock.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/widgets/board_lock_preference.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/screens/comunicador_screen.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';

class FakeLock extends BoardLockBackend {
  BoardLockStatus current = const BoardLockStatus(canLockFully: true);
  final calls = <String>[];
  Completer<void>? starting;
  bool decline = false, fail = false;
  @override
  Future<BoardLockStatus> status() async {
    if (fail) throw StateError('Canal no disponible');
    return current;
  }

  @override
  Future<void> start() async {
    calls.add('start');
    if (starting != null) await starting!.future;
    if (!decline) {
      current = const BoardLockStatus(
        mode: BoardLockMode.locked,
        canLockFully: true,
      );
    }
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    current = const BoardLockStatus(canLockFully: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'preferencias antiguas conservan bloqueo y cada perfil puede desactivarlo',
    () async {
      final dir = await Directory.systemTemp.createTemp('tuki_lock_');
      try {
        final store = ProfileSettingsStore(directory: dir);
        expect(ProfileSettings.fromJson({'version': 1}).lockOnBoard, isTrue);
        await store.save(1, const ProfileSettings(lockOnBoard: false));
        expect(
          (await store.load(1)).copyWith(echoWords: false).lockOnBoard,
          isFalse,
        );
        expect((await store.load(2)).lockOnBoard, isTrue);
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'salida adulta se ejecuta después de una entrada todavía pendiente',
    () async {
      final backend = FakeLock()..starting = Completer<void>();
      final lock = BoardLockController(backend: backend);
      final entering = lock.enter(enabled: true);
      await Future<void>.delayed(Duration.zero);
      final exiting = lock.releaseForAdult();
      backend.starting!.complete();
      await Future.wait([entering, exiting]);
      expect(backend.calls, ['start', 'stop']);
      expect(lock.status.active, isFalse);
      lock.dispose();
    },
  );

  test('desactivado no inicia bloqueo y libera un bloqueo anterior', () async {
    final backend = FakeLock();
    final lock = BoardLockController(backend: backend);
    await lock.enter(enabled: false);
    expect(backend.calls, isEmpty);
    await lock.enter(enabled: true);
    expect(lock.status.mode, BoardLockMode.locked);
    await lock.enter(enabled: false);
    expect(backend.calls, ['start', 'stop']);
    expect(lock.status.active, isFalse);
    lock.dispose();
  });

  test(
    'cancelar fijación no vuelve a pedirla al consultar o reanudar',
    () async {
      final backend = FakeLock()..decline = true;
      final lock = BoardLockController(backend: backend);
      await lock.enter(enabled: true);
      await lock.refresh();
      await lock.refresh();
      expect(backend.calls, ['start']);
      expect(lock.notice, contains('no activo'));
      lock.dispose();
    },
  );

  test(
    'un fallo de consulta retira el estado de protección anterior',
    () async {
      final backend = FakeLock();
      final lock = BoardLockController(backend: backend);
      await lock.enter(enabled: true);
      backend.fail = true;
      await lock.refresh();
      expect(lock.status.mode, BoardLockMode.unavailable);
      expect(lock.notice, contains('No se pudo comprobar'));
      lock.dispose();
    },
  );

  test('fijación simple nunca se presenta como bloqueo completo', () async {
    final backend = FakeLock()
      ..current = const BoardLockStatus(mode: BoardLockMode.pinned);
    final lock = BoardLockController(backend: backend);
    await lock.enter(enabled: true);
    expect(backend.calls, isEmpty);
    expect(lock.notice, contains('requiere configurar'));
    lock.dispose();
  });

  test('contrato nativo distingue modo fijado y completo', () async {
    const channel = AndroidBoardLockBackend.channel;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'status') {
        return {'mode': 'pinned', 'canLockFully': false};
      }
      return null;
    });
    try {
      final backend = AndroidBoardLockBackend();
      expect((await backend.status()).mode, BoardLockMode.pinned);
      await backend.start();
      await backend.stop();
      expect(calls, ['status', 'start', 'stop']);
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  testWidgets(
    'adulto puede alternar la opción y ve la limitación del dispositivo personal',
    (tester) async {
      var enabled = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => BoardLockPreference(
                enabled: enabled,
                backend: FakeLock()..current = const BoardLockStatus(),
                onChanged: (value) => setState(() => enabled = value),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('dispositivo dedicado'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('lock-on-board')));
      await tester.pump();
      expect(enabled, isFalse);
      await tester.tap(find.byKey(const ValueKey('lock-on-board')));
      await tester.pump();
      expect(enabled, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('el bloqueo solo se libera tras PIN correcto', (tester) async {
    Future<void> settleIo() async {
      for (var n = 0; n < 8; n++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
    }

    late Directory directory;
    late ProfileSettingsStore store;
    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('tuki_pin_lock_');
      store = ProfileSettingsStore(directory: directory);
    });
    final profile = sampleProfile();
    final repo = FakeRepository(
      {
        10: Tablero()
          ..id = 10
          ..nombre = 'Inicio',
      },
      {
        10: [picture(1, 'Agua')],
      },
      [profile],
    );
    final controller = ComunicadorController(
      repository: repo,
      profile: profile,
      settingsStore: store,
      audio: AudioService.testing(FakeSpeech()),
    );
    final backend = FakeLock();
    final lock = BoardLockController(backend: backend);
    await tester.pumpWidget(
      MaterialApp(
        home: ComunicadorScreen(
          isarRepository: repo,
          securityService: FakeSecurity(),
          perfilNino: profile,
          controller: controller,
          boardLock: lock,
        ),
      ),
    );
    await tester.runAsync(() async {
      await controller.initialize();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(
      backend.calls,
      ['start'],
      reason:
          'loading=${controller.state.loading}, boardError=${controller.state.error}, requested=${lock.requested}, lockError=${lock.error}',
    );
    await tester.tap(find.byTooltip('Acceso de adulto'));
    await settleIo();
    await tester.enterText(find.byType(TextField), '0000');
    await tester.tap(find.text('Entrar'));
    await settleIo();
    expect(backend.calls, ['start']);
    expect(find.textContaining('PIN incorrecto'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '4826');
    await tester.tap(find.text('Entrar'));
    await settleIo();
    expect(backend.calls, ['start', 'stop']);
    expect(find.text('Configuración de adulto'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await store.flush();
      await directory.delete(recursive: true);
    });
  });
}
