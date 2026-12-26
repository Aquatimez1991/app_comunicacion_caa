import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/audio/audio_service.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/theme/app_theme.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/screens/administrador_screen.dart';
import 'package:app_comunicacion_caa/features/communicator/application/comunicador_controller.dart';
import 'package:app_comunicacion_caa/features/communicator/presentation/screens/comunicador_screen.dart';
import 'package:app_comunicacion_caa/features/my_day/application/day_controller.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_words.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/features/my_day/presentation/widgets/day_card.dart';
import 'package:app_comunicacion_caa/features/my_day/presentation/widgets/day_panel.dart';
import 'package:app_comunicacion_caa/features/my_day/presentation/widgets/day_view.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'package:app_comunicacion_caa/shared/widgets/bundled_pictogram.dart';
import 'support/fakes.dart';

class MemorySettings extends ProfileSettingsStore {
  ProfileSettings value;
  MemorySettings(this.value);
  @override
  Future<ProfileSettings> load(int profileId) async => value;
  @override
  Future<void> save(int profileId, ProfileSettings settings) async =>
      value = settings;
}

class MemoryDays extends DayStore {
  DayAgenda agenda;
  bool broken = false;
  MemoryDays([this.agenda = const DayAgenda()]);
  @override
  Future<DayAgenda> load(int profileId) async =>
      broken ? throw const FormatException('roto') : agenda;
  @override
  Future<void> save(int profileId, DayAgenda value) async => agenda = value;
}

class RemovingRepository extends FakeRepository {
  RemovingRepository(super.boards, super.pictures, super.profiles);
  @override
  Future<void> eliminarPictograma(int id) async {
    for (final list in pictures.values) {
      list.removeWhere((p) => p.id == id);
    }
  }
}

/// Miércoles.
final today = DateTime(2026, 3, 4, 9);

DayAgenda school() => DayWords.examples.fold(
  const DayAgenda(),
  (agenda, plan) => agenda.addPlan(plan),
);

int idOf(DayAgenda agenda, String text) =>
    agenda.day(today).entries.firstWhere((e) => e.step.text == text).step.id;

const scenarios = [
  (name: 'telefono', size: Size(390, 844), scale: 1.0),
  (name: 'telefono-texto-ampliado', size: Size(390, 844), scale: 2.0),
  (name: 'telefono-horizontal', size: Size(844, 390), scale: 1.0),
  (name: 'tablet-horizontal', size: Size(961, 601), scale: 1.0),
  (name: 'tablet-vertical', size: Size(601, 961), scale: 1.0),
  (name: 'tablet-baja', size: Size(853, 533), scale: 1.0),
];

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Fuera del reloj simulado: si no, nunca termina de cargarse.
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

  final boundary = GlobalKey();

  void resize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget home, [double scale = 1]) => RepaintBoundary(
    key: boundary,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light.copyWith(
        textTheme: AppTheme.light.textTheme.apply(fontFamily: 'QAText'),
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  );

  /// Alterna el reloj real, que decodifica, y el simulado, que lo recoge.
  Future<void> loadImages(WidgetTester tester) async {
    await tester.pumpAndSettle();
    for (var i = 0; i < 100; i++) {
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

  Future<void> photograph(WidgetTester tester, String name) => tester.runAsync(
    () async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('.artifacts/my-day-qa/$name.png');
      await file.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    },
  );

  late FakeSpeech speech;
  late DateTime now;
  late MemoryDays days;

  /// El comunicador completo, con el día a un toque.
  Future<ComunicadorController> open(
    WidgetTester tester, {
    double scale = 1,
    ProfileSettings settings = const ProfileSettings(legacyLayout: false),
  }) async {
    speech = FakeSpeech();
    now = today;
    final audio = AudioService.testing(speech);
    final root = Tablero()
      ..id = 10
      ..nombre = 'Inicio';
    final repo = FakeRepository(
      {10: root},
      {
        10: [
          picture(
            1,
            'Agua',
            path: File('assets/pictograms/32464.png').absolute.path,
          ),
          picture(2, 'Escuela'),
        ],
      },
      [sampleProfile()],
    );
    final controller = ComunicadorController(
      repository: repo,
      profile: sampleProfile(),
      settingsStore: MemorySettings(settings),
      audio: audio,
    );
    await tester.pumpWidget(
      app(
        ComunicadorScreen(
          isarRepository: repo,
          securityService: FakeSecurity(),
          perfilNino: sampleProfile(),
          controller: controller,
          dayController: DayController(
            profileId: 1,
            audio: audio,
            store: days,
            clock: () => now,
          ),
        ),
        scale,
      ),
    );
    await controller.initialize();
    await tester.pumpAndSettle();
    await loadImages(tester);
    return controller;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  for (final scenario in scenarios) {
    testWidgets('Mi día en ${scenario.name}', (tester) async {
      resize(tester, scenario.size);
      final semantics = tester.ensureSemantics();
      var agenda = school();
      agenda = agenda
          .goTo(today, idOf(agenda, 'Vestirse'))
          .toggleSkipped(today, idOf(agenda, 'Escuela'));
      days = MemoryDays(agenda);
      await open(tester, scale: scenario.scale);

      Future<void> check(String view) async {
        await loadImages(tester);
        expect(tester.takeException(), isNull);
        if (scenario.scale == 1) {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        await photograph(tester, '${scenario.name}-$view');
      }

      final help = tester.getRect(find.text('Ayuda'));
      final lock = tester.getRect(find.byTooltip('Acceso de adulto'));
      await check('tablero');
      await tester.tap(find.text('Mi día'));
      await tester.pumpAndSettle();
      await check('ahora');
      // Los apoyos y el candado no se mueven.
      expect(tester.getRect(find.text('Ayuda')), help);
      expect(tester.getRect(find.byTooltip('Acceso de adulto')), lock);
      expect(find.bySemanticsLabel('Ahora: Vestirse'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Después: Cepillarse los dientes'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Hoy no: Escuela'), findsOneWidget);
      // Tampoco los botones del día, aunque aparezca un mensaje de apoyo.
      final done = tester.getRect(find.text('Terminé'));
      final undo = tester.getRect(find.text('Deshacer'));
      await tester.tap(find.text('Ayuda'));
      await tester.pumpAndSettle();
      expect(find.text('Ayuda'), findsNWidgets(2));
      await check('ayuda');
      expect(tester.getRect(find.text('Terminé')), done);
      expect(tester.getRect(find.text('Deshacer')), undo);

      days.agenda = days.agenda.show(wholeDay: true);
      await tester.tap(find.text('Mi tablero'));
      await tester.pumpAndSettle();
      await close(tester);
      await open(tester, scale: scenario.scale);
      await tester.tap(find.text('Mi día'));
      await tester.pumpAndSettle();
      await check('todo');
      expect(find.bySemanticsLabel('Ahora: Vestirse'), findsOneWidget);
      if (scenario.scale == 1) {
        expect(find.bySemanticsLabel('Hecho: Desayunar'), findsOneWidget);
      }
      await close(tester);
      semantics.dispose();
    });
  }

  testWidgets('el niño avanza, vuelve atrás y sigue pudiendo pedir', (
    tester,
  ) async {
    resize(tester, const Size(961, 601));
    days = MemoryDays(school());
    final controller = await open(tester);
    await tester.tap(find.text('AGUA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi día'));
    await tester.pumpAndSettle();
    expect(find.byType(DayCard), findsNWidgets(2));
    expect(find.text('DESPERTARSE'), findsOneWidget);
    final button = tester.getRect(find.text('Terminé'));

    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(speech.spoken.last, 'Terminé. Ahora, Desayunar');
    expect(find.text('DESPERTARSE'), findsNothing);
    expect(days.agenda.day(today).current!.step.text, 'Desayunar');
    // «Terminé» sigue en su sitio aunque aparezca «Deshacer».
    expect(tester.getRect(find.text('Terminé')), button);

    await tester.tap(find.text('Ayuda'));
    await tester.pumpAndSettle();
    expect(find.text('Ayuda'), findsNWidgets(2));
    await tester.tap(find.text('VESTIRSE'));
    await tester.pumpAndSettle();
    expect(speech.spoken.last, 'Vestirse');
    expect(find.text('Ayuda'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('DESPERTARSE'), findsOneWidget);

    // Volver al tablero conserva su frase.
    await binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DayView), findsNothing);
    expect(controller.state.phrase.single.texto, 'Agua');
    await tester.tap(find.text('Mi día'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ir al tablero de inicio'));
    await tester.pumpAndSettle();
    expect(find.byType(DayView), findsNothing);
    await close(tester);
  });

  testWidgets('el final del día y un día sin preparar se explican', (
    tester,
  ) async {
    resize(tester, const Size(390, 844));
    var agenda = const DayAgenda().addPlan(
      const DayPlan(
        name: 'Colegio',
        weekdays: {3},
        steps: [DayStep(text: 'Escuela', symbol: 'Escuela')],
      ),
    );
    days = MemoryDays(agenda);
    await open(tester);
    await tester.tap(find.text('Mi día'));
    await tester.pumpAndSettle();
    expect(find.byType(DayCard), findsOneWidget);
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(speech.spoken.last, 'Terminé.');
    expect(find.text('Ya está todo por hoy.'), findsOneWidget);
    expect(find.text('Terminé'), findsNothing);
    expect(find.text('Deshacer'), findsOneWidget);
    // A medianoche, con la pantalla abierta, cambia solo.
    now = today.add(const Duration(days: 1));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Hoy no hay nada preparado.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('sin días preparados, el tablero queda como estaba', (
    tester,
  ) async {
    resize(tester, const Size(390, 844));
    days = MemoryDays();
    await open(tester);
    expect(find.text('Mi día'), findsNothing);
    expect(find.text('AGUA'), findsOneWidget);
    await close(tester);
    // Un archivo ilegible tampoco estorba.
    days.broken = true;
    await open(tester);
    expect(find.text('Mi día'), findsNothing);
    expect(find.text('AGUA'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('todo el día sigue a lo que toca ahora', (tester) async {
    for (final (size, scale) in const [
      (Size(961, 601), 1.0),
      (Size(390, 844), 1.0),
      (Size(390, 844), 2.0),
    ]) {
      resize(tester, size);
      days = MemoryDays(school().show(wholeDay: true));
      await open(tester, scale: scale);
      await tester.tap(find.text('Mi día'));
      await tester.pumpAndSettle();
      for (final _ in DayWords.examples.first.steps) {
        final current = find.byWidgetPredicate(
          (w) => w is DayCard && w.current,
        );
        expect(current, findsOneWidget);
        final shown = tester.getRect(find.byType(DayView));
        final card = tester.getRect(current);
        expect(shown.contains(card.topLeft), isTrue);
        expect(shown.contains(card.bottomRight), isTrue);
        await tester.tap(find.text('Terminé'));
        await tester.pumpAndSettle();
        now = now.add(const Duration(seconds: 5));
      }
      expect(find.text('Terminé'), findsNothing);
      expect(tester.takeException(), isNull);
      await close(tester);
    }
  });

  group('panel del adulto', () {
    Future<void> openPanel(
      WidgetTester tester, {
      Size size = const Size(961, 1400),
      double scale = 1,
    }) async {
      resize(tester, size);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: DayPanel(
              profile: sampleProfile(),
              pictures: [
                picture(1, 'Agua'),
                picture(
                  2,
                  'Escuela',
                  path: File('assets/pictograms/32464.png').absolute.path,
                ),
                picture(3, 'Natación'),
              ],
              store: days,
              clock: () => today,
            ),
          ),
          scale,
        ),
      );
      await tester.pumpAndSettle();
      await loadImages(tester);
    }

    Future<void> press(WidgetTester tester, Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Finder inRow(String name, String action) => find.descendant(
      of: find
          .ancestor(of: find.text(name), matching: find.byType(LayoutBuilder))
          .first,
      matching: find.text(action),
    );

    testWidgets('empieza con un ejemplo unido a su tablero', (tester) async {
      days = MemoryDays();
      await openPanel(tester);
      await photograph(tester, 'panel-vacio');
      await press(tester, find.text('Empezar con un ejemplo'));
      expect(days.agenda.plans, hasLength(2));
      expect(
        days.agenda.plans.first.steps
            .firstWhere((s) => s.text == 'Escuela')
            .picture,
        2,
      );
      await loadImages(tester);
      expect(find.text('Hoy, miércoles'), findsOneWidget);
      expect(find.text('Lunes a viernes · 12 actividades'), findsOneWidget);
      expect(find.text('Sábado y domingo · 12 actividades'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await photograph(tester, 'panel-hoy');
    });

    testWidgets('ajusta el día de hoy y vuelve al de siempre', (tester) async {
      days = MemoryDays(school());
      await openPanel(tester);
      List<String> shown() => [
        for (final e in days.agenda.day(today).entries) e.step.text,
      ];
      await press(tester, inRow('Escuela', 'Hoy no'));
      expect(days.agenda.day(today).entries[4].status, DayStatus.skipped);
      await press(tester, inRow('Vestirse', 'Toca ahora'));
      expect(days.agenda.day(today).current!.step.text, 'Vestirse');
      await press(tester, find.text('Añadir solo hoy'));
      await tester.enterText(find.byType(TextField), 'medi');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Médico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Añadir 1 actividad'));
      await tester.pumpAndSettle();
      expect(shown().sublist(2, 5), [
        'Vestirse',
        'Médico',
        'Cepillarse los dientes',
      ]);
      await press(tester, find.byTooltip('Mover Médico después').first);
      expect(shown()[4], 'Médico');
      expect(find.text('Nuevo hoy'), findsOneWidget);
      await press(tester, find.text('Volver al día de siempre'));
      expect(shown(), isNot(contains('Médico')));
      expect(days.agenda.day(today).current!.step.text, 'Vestirse');
      expect(find.text('Volver al día de siempre'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('prepara un día en blanco, en el orden elegido', (
      tester,
    ) async {
      days = MemoryDays();
      await openPanel(tester);
      await press(tester, find.text('Empezar en blanco'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(find.byType(TextField), '  Vacaciones ');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(days.agenda.plans.single.name, 'Vacaciones');
      expect(days.agenda.plans.single.weekdays, hasLength(7));
      expect(find.text('Toda la semana · sin actividades'), findsOneWidget);
      await press(tester, find.text('Añadir actividades'));
      await loadImages(tester);
      for (final name in ['Playa', 'Despertarse', 'Natación', 'Playa']) {
        await press(tester, find.text(name).first);
      }
      expect(find.text('Despertarse → Natación'), findsOneWidget);
      await press(tester, find.text('Playa').first);
      await photograph(tester, 'panel-elegir');
      await tester.tap(find.text('Añadir 3 actividades'));
      await tester.pumpAndSettle();
      expect(days.agenda.plans.single.steps.map((s) => s.text), [
        'Despertarse',
        'Natación',
        'Playa',
      ]);
      expect(days.agenda.plans.single.steps[1].picture, 3);
      await photograph(tester, 'panel-plan');
      await press(tester, find.widgetWithText(FilterChip, 'Domingo'));
      expect(days.agenda.plans.single.weekdays, isNot(contains(7)));
      await press(tester, find.text('Todo el día'));
      expect(days.agenda.wholeDay, isTrue);
      await press(tester, find.text('Quitar este día'));
      await tester.tap(find.text('Conservar'));
      await tester.pumpAndSettle();
      expect(days.agenda.plans, hasLength(1));
      await press(tester, find.text('Quitar este día'));
      await tester.tap(find.widgetWithText(FilledButton, 'Quitar'));
      await tester.pumpAndSettle();
      expect(days.agenda.plans, isEmpty);
      expect(find.text('Empezar con un ejemplo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('cabe en un teléfono con el texto ampliado', (tester) async {
      days = MemoryDays(school());
      await openPanel(tester, size: const Size(390, 844), scale: 2);
      await photograph(tester, 'panel-telefono');
      await tester.scrollUntilVisible(
        find.text('Preparar otro día'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await press(tester, find.text('Día de colegio'));
      await press(tester, find.text('Añadir actividades'));
      await loadImages(tester);
      await photograph(tester, 'panel-elegir-telefono');
      expect(tester.takeException(), isNull);
    });

    testWidgets('unos días ilegibles se pueden preparar de nuevo', (
      tester,
    ) async {
      days = MemoryDays()..broken = true;
      await openPanel(tester);
      expect(find.textContaining('No se pudieron recuperar'), findsOneWidget);
      await tester.tap(find.text('Preparar los días de nuevo'));
      await tester.pumpAndSettle();
      expect(find.text('Empezar con un ejemplo'), findsOneWidget);
    });
  });

  testWidgets('retirar un pictograma del tablero no rompe «Mi día»', (
    tester,
  ) async {
    resize(tester, const Size(961, 1400));
    final folder = await tester.runAsync(
      () => Directory.systemTemp.createTemp('tuki_admin_'),
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder!.path,
    );
    final repo = RemovingRepository(
      {
        10: Tablero()
          ..id = 10
          ..nombre = 'Inicio',
      },
      {
        10: [picture(1, 'Agua'), picture(2, 'Natación')],
      },
      [sampleProfile()],
    );
    await tester.runAsync(
      () => DayStore(directory: folder).save(
        1,
        const DayAgenda().addPlan(
          const DayPlan(
            name: 'Colegio',
            weekdays: {1, 2, 3, 4, 5, 6, 7},
            steps: [DayStep(text: 'Natación', picture: 2)],
          ),
        ),
      ),
    );
    Future<void> settle() async {
      // Cada paso de lectura o escritura necesita una vuelta de los relojes.
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      app(
        AdministradorScreen(
          isarRepository: repo,
          perfilNino: sampleProfile(),
          abrirMiDia: true,
        ),
      ),
    );
    await settle();
    // Viniendo de «Mi día», se abre en su pestaña.
    expect(find.text('El día de Perfil de prueba'), findsOneWidget);
    expect(find.text('Natación'), findsOneWidget);
    await tester.tap(find.text('Tablero'));
    await settle();
    await tester.tap(find.text('Retirar').first);
    await settle();
    expect(find.textContaining('También está en «Mi día»'), findsNothing);
    await tester.tap(find.text('Conservar'));
    await settle();
    await tester.tap(find.text('Retirar').last);
    await settle();
    expect(find.textContaining('También está en «Mi día»'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Retirar'));
    await settle();
    expect(repo.pictures[10]!.map((p) => p.texto), ['Agua']);
    final step = (await tester.runAsync(
      () => DayStore(directory: folder).load(1),
    ))!.plans.single.steps.single;
    expect((step.text, step.picture), ('Natación', null));
    expect(tester.takeException(), isNull);
    await close(tester);
    await tester.runAsync(() => folder!.delete(recursive: true));
  });
}
