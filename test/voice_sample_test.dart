import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/features/voice_lab/voice_sample_screen.dart';
import 'package:app_comunicacion_caa/features/voice_lab/voice_sample_service.dart';

class FakeSampleBackend implements VoiceSampleBackend {
  int starts = 0, deletes = 0, stops = 0, cancels = 0, exports = 0;
  bool deny = false, saved = false, recording = false, exportSaved = true;
  @override
  Future<VoiceSampleStatus> status(int profileId) async => VoiceSampleStatus(
    hasSample: saved,
    recording: recording,
    path: saved ? '/sample.wav' : null,
  );
  @override
  Future<void> start(int profileId) async {
    starts++;
    if (deny) {
      throw PlatformException(
        code: 'MICROPHONE_DENIED',
        message: 'Micrófono no autorizado.',
      );
    }
    recording = true;
  }

  @override
  Future<void> stop(int profileId) async {
    stops++;
    saved = true;
    recording = false;
  }

  @override
  Future<void> cancel(int profileId) async {
    cancels++;
    recording = false;
  }

  @override
  Future<void> delete(int profileId) async {
    deletes++;
    saved = false;
  }

  @override
  Future<bool> export(int profileId) async {
    exports++;
    return exportSaved;
  }

  @override
  Future<void> preview(String path) async {}
  @override
  Future<void> stopPreview() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> open(WidgetTester tester, FakeSampleBackend backend) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: VoiceSampleScreen(profileId: 7, backend: backend)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> authorize(WidgetTester tester) async {
    for (final key in ['father-adult', 'voice-authorized']) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const ValueKey('record-voice')));
  }

  testWidgets(
    'la captura exige ambas aceptaciones expresas, sin marcas iniciales',
    (tester) async {
      final backend = FakeSampleBackend();
      await open(tester, backend);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('father-adult')),
            )
            .value,
        isFalse,
      );
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('voice-authorized')),
            )
            .value,
        isFalse,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('record-voice')))
            .onPressed,
        isNull,
      );
      await authorize(tester);
      await tester.tap(find.byKey(const ValueKey('record-voice')));
      await tester.pumpAndSettle();
      expect(backend.starts, 1);
      expect(find.textContaining('Grabando:'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'denegar micrófono no genera una muestra ni bloquea la pantalla',
    (tester) async {
      final backend = FakeSampleBackend()..deny = true;
      await open(tester, backend);
      await authorize(tester);
      await tester.tap(find.byKey(const ValueKey('record-voice')));
      await tester.pumpAndSettle();
      expect(find.text('Micrófono no autorizado.'), findsOneWidget);
      expect(backend.saved, isFalse);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('record-voice')))
            .onPressed,
        isNotNull,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'borrar la muestra necesita confirmar y retira las aceptaciones',
    (tester) async {
      final backend = FakeSampleBackend()..saved = true;
      await open(tester, backend);
      await authorize(tester);
      await tester.ensureVisible(find.text('Borrar muestra y autorización'));
      await tester.tap(find.text('Borrar muestra y autorización'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conservar'));
      await tester.pumpAndSettle();
      expect(backend.deletes, 0);
      await tester.tap(find.text('Borrar muestra y autorización'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borrar'));
      await tester.pumpAndSettle();
      expect(backend.deletes, 1);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('voice-authorized')),
            )
            .value,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'el canal recibe texto, versión y momento de la autorización por perfil',
    () async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(NativeVoiceSampleBackend.channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      try {
        await NativeVoiceSampleBackend().start(7);
        final arguments = calls.single.arguments as Map;
        expect(arguments['profileId'], 7);
        expect(arguments['adultAuthorized'], isTrue);
        expect(arguments['termsVersion'], voiceTermsVersion);
        expect(arguments['termsText'], voiceTerms);
        expect(arguments['acceptedAtMs'], isA<int>());
      } finally {
        messenger.setMockMethodCallHandler(
          NativeVoiceSampleBackend.channel,
          null,
        );
      }
    },
  );

  testWidgets('exportar conserva la muestra al guardar y al cancelar', (
    tester,
  ) async {
    final backend = FakeSampleBackend()..saved = true;
    await open(tester, backend);
    await tester.ensureVisible(find.byKey(const ValueKey('export-voice')));
    await tester.tap(find.byKey(const ValueKey('export-voice')));
    await tester.pumpAndSettle();
    expect(backend.exports, 1);
    expect(backend.saved, isTrue);
    expect(find.textContaining('Archivo exportado.'), findsOneWidget);
    backend.exportSaved = false;
    await tester.tap(find.byKey(const ValueKey('export-voice')));
    await tester.pumpAndSettle();
    expect(backend.exports, 2);
    expect(backend.saved, isTrue);
    expect(find.textContaining('Exportación cancelada.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no permite exportar mientras se graba', (tester) async {
    final backend = FakeSampleBackend()
      ..saved = true
      ..recording = true;
    await open(tester, backend);
    expect(find.byKey(const ValueKey('export-voice')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
