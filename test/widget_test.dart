import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/security/security_service.dart';
import 'package:app_comunicacion_caa/core/theme/app_theme.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/screens/comunicador_screen.dart';
import 'package:app_comunicacion_caa/features/board_templates/presentation/template_library.dart';
import 'package:app_comunicacion_caa/features/onboarding/presentation/screens/seleccion_perfil_screen.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('QAText');
    font.addFont(
      Future.value(
        ByteData.sublistView(
          await File('C:/Windows/Fonts/arial.ttf').readAsBytes(),
        ),
      ),
    );
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final scenario in [
    (name: 'telefono', size: const Size(390, 844), scale: 1.0),
    (name: 'tablet-horizontal', size: const Size(1024, 600), scale: 1.0),
    (name: 'telefono-texto-ampliado', size: const Size(390, 844), scale: 2.0),
    (name: 'telefono-horizontal', size: const Size(844, 390), scale: 1.0),
  ]) {
    testWidgets(
      'comunicador ${scenario.name}: composición, mensajes y semántica',
      (tester) async {
        await binding.setSurfaceSize(scenario.size);
        tester.view.physicalSize = scenario.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(() => binding.setSurfaceSize(null));
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        late Directory temp;
        late ProfileSettingsStore store;
        await tester.runAsync(() async {
          temp = await Directory.systemTemp.createTemp('tuki_widget_');
          store = ProfileSettingsStore(directory: temp);
          await store.save(
            1,
            const ProfileSettings(legacyLayout: false, uppercase: false),
          );
        });
        final root = Tablero()
          ..id = 10
          ..nombre = 'Inicio';
        final child = Tablero()
          ..id = 20
          ..nombre = 'Comida';
        final repo = FakeRepository(
          {10: root, 20: child},
          {
            10: [
              picture(
                1,
                'Yo',
                color: '#FFF3B0',
                path: File('assets/pictograms/6632.png').absolute.path,
              ),
              picture(
                2,
                'Quiero',
                color: '#B0F2B6',
            path: File('assets/pictograms/5441.png').absolute.path,
              ),
              picture(
                3,
                'Agua',
                color: '#FFD1A9',
                path: File('assets/pictograms/32464.png').absolute.path,
              ),
              picture(
                4,
                'Comida',
                path: File('assets/pictograms/4610.png').absolute.path,
              )..abreTableroDestino.value = child,
            ],
            20: [picture(5, 'Pan')],
          },
          [sampleProfile()],
        );
        final audio = AudioService.testing(FakeSpeech());
        final controller = ComunicadorController(
          repository: repo,
          profile: sampleProfile(),
          settingsStore: store,
          audio: audio,
        );
        final boundary = GlobalKey();
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              theme: AppTheme.light.copyWith(
                textTheme: AppTheme.light.textTheme.apply(fontFamily: 'QAText'),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scenario.scale)),
                child: child!,
              ),
              home: ComunicadorScreen(
                isarRepository: repo,
                securityService: SecurityService(),
                perfilNino: sampleProfile(),
                controller: controller,
              ),
            ),
          ),
        );
        await tester.runAsync(() => controller.initialize());
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          for (final pic in repo.pictures[10]!) {
            if (pic.rutaImagenLocal.isNotEmpty) {
              await precacheImage(
                FileImage(File(pic.rutaImagenLocal)),
                boundary.currentContext!,
              );
            }
          }
          await controller.activate(repo.pictures[10]![0]);
          await controller.activate(repo.pictures[10]![1]);
          await controller.activate(repo.pictures[10]![2]);
        });
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Hablar'), findsOneWidget);
        expect(find.text('Detener voz'), findsOneWidget);
        expect(find.text('No quiero'), findsOneWidget);
        if (scenario.scale == 1.0) {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final output = Directory('.artifacts/redesign-qa');
          await output.create(recursive: true);
          await File(
            '${output.path}/${scenario.name}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        semantics.dispose();
        audio.dispose();
        await tester.runAsync(() async {
          await store.flush();
          await temp.delete(recursive: true);
        });
      },
    );
  }

  testWidgets(
    'plantillas muestran contenido y permiten cancelar sin instalar',
    (tester) async {
      await binding.setSurfaceSize(const Size(1024, 800));
      addTearDown(() => binding.setSurfaceSize(null));
      var installed = false;
      final repo = FakeRepository({}, {}, []);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TemplateLibrary(
              repository: repo,
              profile: sampleProfile(),
              onInstalled: () async {
                installed = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Inicio esencial'), findsOneWidget);
      expect(find.text('Vida cotidiana'), findsOneWidget);
      await tester.tap(find.text('Ver vocabulario y símbolos').first);
      await tester.pumpAndSettle();
      expect(find.text('Núcleo de comunicación'), findsOneWidget);
      expect(find.text('Añadir al tablero'), findsOneWidget);
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(installed, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('un perfil vacío solicita PIN antes de abrir edición', (
    tester,
  ) async {
    final profile = sampleProfile();
    final repo = FakeRepository({}, {}, [profile]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SeleccionPerfilScreen(
          isarRepository: repo,
          securityService: FakeSecurity(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(profile.nombre));
    await tester.pumpAndSettle();
    expect(find.text('Acceso de adulto'), findsOneWidget);
    expect(find.text('Configuración de adulto'), findsNothing);
    await tester.tap(find.text('Volver al comunicador'));
    await tester.pumpAndSettle();
    expect(find.text(profile.nombre), findsOneWidget);
    expect(find.text('Acceso de adulto'), findsNothing);
  });
}
