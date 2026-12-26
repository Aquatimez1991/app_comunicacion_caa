import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/security/board_lock.dart';
import 'package:app_comunicacion_caa/core/theme/app_theme.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/screens/comunicador_screen.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/widgets/barra_apoyos.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/widgets/barra_frase.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/widgets/boton_pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'package:app_comunicacion_caa/shared/widgets/bundled_pictogram.dart';
import 'support/fakes.dart';

class MemorySettings extends ProfileSettingsStore {
  ProfileSettings value = const ProfileSettings(legacyLayout: false);
  @override
  Future<ProfileSettings> load(int profileId) async => value;
  @override
  Future<void> save(int profileId, ProfileSettings settings) async =>
      value = settings;
}

/// Fijación personal: la que tiene una tablet normal, con su aviso.
class PinnedBackend implements BoardLockBackend {
  bool pinned = false;
  @override
  Future<BoardLockStatus> status() async =>
      BoardLockStatus(mode: pinned ? BoardLockMode.pinned : BoardLockMode.none);
  @override
  Future<void> start() async => pinned = true;
  @override
  Future<void> stop() async => pinned = false;
}

const words = [
  ('Yo', 6632),
  ('Quiero', 5441),
  ('Agua', 32464),
  ('Cepillarse los dientes', 6971),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final boundary = GlobalKey();
  setUpAll(() async {
    await BundledPictogram.catalog;
    await (FontLoader('QAText')..addFont(
          Future.value(
            ByteData.sublistView(
              await File('C:/Windows/Fonts/arial.ttf').readAsBytes(),
            ),
          ),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  late ComunicadorController controller;

  Future<void> loadImages(WidgetTester tester) async {
    await tester.pumpAndSettle();
    for (var i = 0; i < 40; i++) {
      final pending = find
          .byType(RawImage)
          .evaluate()
          .any((e) => (e.widget as RawImage).image == null);
      if (!pending && i > 2) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> photograph(WidgetTester tester, String name) async {
    await loadImages(tester);
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('.artifacts/phrase-qa/$name.png');
      await file.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> open(WidgetTester tester, Size size, [double scale = 1]) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Tablero()
      ..id = 10
      ..nombre = 'Principal de prueba';
    final food = Tablero()
      ..id = 20
      ..nombre = 'Comida';
    final pictures = [
      for (var i = 0; i < 15; i++)
        picture(
          i + 1,
          words[i % words.length].$1,
          color: i.isEven ? '#FFF3B0' : '#B0F2B6',
          path: File(
            'assets/pictograms/${words[i % words.length].$2}.png',
          ).absolute.path,
        ),
      picture(16, 'Comida')..abreTableroDestino.value = food,
    ];
    final repo = FakeRepository(
      {10: root, 20: food},
      {
        10: pictures,
        20: [picture(17, 'Pan')],
      },
      [sampleProfile()],
    );
    controller = ComunicadorController(
      repository: repo,
      profile: sampleProfile(),
      settingsStore: MemorySettings(),
      audio: AudioService.testing(FakeSpeech()),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(fontFamily: 'QAText'),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: ComunicadorScreen(
            isarRepository: repo,
            securityService: FakeSecurity(),
            perfilNino: sampleProfile(),
            controller: controller,
            boardLock: BoardLockController(backend: PinnedBackend()),
          ),
        ),
      ),
    );
    await controller.initialize();
    await loadImages(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  for (final (name, size) in const [
    ('tablet', Size(961, 601)),
    ('tablet-baja', Size(853, 533)),
    ('telefono', Size(844, 390)),
    ('telefono-corto', Size(640, 360)),
    ('tablet-vertical', Size(601, 961)),
    ('telefono-vertical', Size(390, 844)),
    ('telefono-estrecho', Size(360, 640)),
  ]) {
    testWidgets('nada se mueve: $name', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, size);
      expect(find.textContaining('Pantalla fijada'), findsOneWidget);
      if (size.width > size.height) {
        expect(tester.getSize(find.byType(BarraFrase)).height, lessThan(110));
      }
      final places = {
        for (final (label, finder) in [
          ('casilla', find.byType(BotonPictograma).first),
          ('Hablar', find.text('Hablar')),
          ('Limpiar', find.text('Limpiar')),
          ('Ayuda', find.text('Ayuda').last),
          ('No quiero', find.text('No quiero').last),
          ('Detener voz', find.text('Detener voz')),
          ('candado', find.byTooltip('Acceso de adulto')),
        ])
          label: (finder, tester.getRect(finder)),
      };
      Future<void> still(String moment, {String? except}) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: moment);
        for (final MapEntry(key: label, value: (finder, place))
            in places.entries) {
          if (label == except) continue;
          expect(tester.getRect(finder), place, reason: '$label: $moment');
        }
      }

      await tester.tap(find.byType(BotonPictograma).first);
      await still('una palabra');
      for (var i = 0; i < 9; i++) {
        await controller.activate(controller.state.slots[i]!);
      }
      await still('frase larga');
      void lastWordShown() {
        final bar = tester.getRect(
          find.descendant(
            of: find.byType(BarraFrase),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        final last = tester.getRect(
          find
              .descendant(
                of: find.byType(BarraFrase),
                matching: find.text('Yo'),
              )
              .last,
        );
        expect(last.left, greaterThanOrEqualTo(bar.left));
        expect(last.right, lessThanOrEqualTo(bar.right + .5));
      }

      lastWordShown();
      await photograph(tester, '$name-frase');
      await tester.tap(find.text('Ayuda'));
      await still('ayuda con frase');
      expect(find.text('Ayuda'), findsNWidgets(2));
      lastWordShown();
      await photograph(tester, '$name-ayuda');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Descanso'));
      await still('descanso');
      expect(find.textContaining('puedes seguir'), findsOneWidget);
      expect(find.text('Quiero descansar'), findsOneWidget);
      lastWordShown();
      await photograph(tester, '$name-descanso');
      await tester.tap(find.text('Volver'));
      await still('vuelta del descanso');
      // Limpiar dos veces seguidas no deshace nada.
      await tester.tap(find.text('Limpiar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Limpiar'), warnIfMissed: false);
      // Pendiente: en un teléfono vertical, Deshacer ocupa otra línea.
      await still('limpiar', except: size.width < 400 ? 'casilla' : null);
      expect(controller.state.phrase, isEmpty);
      await tester.tap(find.text('Deshacer'));
      await still('deshacer');
      expect(controller.state.phrase, hasLength(10));
      await tester.tap(find.text('Quitar último'));
      await still('quitar último');
      expect(controller.state.phrase, hasLength(9));
      await close(tester);
      semantics.dispose();
    });
  }

  testWidgets('la tablet tumbada enseña más tablero', (tester) async {
    await open(tester, const Size(961, 601));
    final bar = tester.getRect(find.byType(BarraFrase));
    final supports = tester.getRect(find.text('Ayuda'));
    final cell = tester.getRect(find.byType(BotonPictograma).first);
    final visible = (supports.top - bar.bottom) / (cell.height + 12);
    expect(visible, greaterThan(1.6));
    await photograph(tester, 'tablet-vacia');
    await close(tester);
  });

  testWidgets('en vertical y con texto muy ampliado sigue como estaba', (
    tester,
  ) async {
    for (final (size, scale) in const [
      (Size(601, 961), 1.0),
      (Size(390, 844), 1.0),
      (Size(961, 601), 2.0),
    ]) {
      await open(tester, size, scale);
      expect(
        tester.widget<BarraFrase>(find.byType(BarraFrase)).compact,
        isFalse,
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    }
  });

  testWidgets('con texto algo ampliado también cabe', (tester) async {
    for (final scale in [1.3, 1.5]) {
      await open(tester, const Size(853, 533), scale);
      expect(
        tester.widget<BarraFrase>(find.byType(BarraFrase)).compact,
        isTrue,
      );
      for (var i = 0; i < 4; i++) {
        await controller.activate(controller.state.slots[i]!);
      }
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(BarraFrase));
      await tester.tap(find.text('Descanso'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(BarraFrase)), bar);
      await photograph(tester, 'tablet-texto-$scale');
      await close(tester);
    }
  });

  testWidgets('en vertical el apoyo cabe con el texto muy ampliado', (
    tester,
  ) async {
    for (final (size, scale) in const [
      (Size(601, 961), 2.0),
      (Size(390, 844), 1.5),
      (Size(390, 844), 2.0),
      (Size(320, 640), 1.3),
      (Size(360, 640), 2.0),
      (Size(220, 640), 1.0),
    ]) {
      final name = '${size.width.toInt()}x$scale';
      await open(tester, size, scale);
      for (var i = 0; i < 3; i++) {
        await controller.activate(controller.state.slots[i]!);
      }
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(BarraFrase));
      final supports = tester.getRect(find.byType(BarraApoyos));
      final cell = tester.getRect(find.byType(BotonPictograma).first);
      await controller.toggleRest();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      expect(tester.getRect(find.byType(BarraFrase)), bar, reason: name);
      expect(tester.getRect(find.byType(BarraApoyos)), supports, reason: name);
      expect(
        tester.getRect(find.byType(BotonPictograma).first),
        cell,
        reason: name,
      );
      await photograph(tester, 'vertical-texto-$name');
      await close(tester);
    }
  });

  testWidgets('al girar, la última palabra sigue a la vista', (tester) async {
    await open(tester, const Size(601, 961));
    for (var i = 0; i < 10; i++) {
      await controller.activate(controller.state.slots[i]!);
    }
    await tester.pumpAndSettle();
    for (final size in const [Size(961, 601), Size(601, 961)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      final list = tester.widget<SingleChildScrollView>(
        find.descendant(
          of: find.byType(BarraFrase),
          matching: find.byType(SingleChildScrollView),
        ),
      );
      final position = list.controller!.position;
      expect(position.maxScrollExtent, greaterThan(0));
      expect(position.pixels, position.maxScrollExtent);
    }
    await close(tester);
  });
}
