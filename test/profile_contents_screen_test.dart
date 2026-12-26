import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/database/board_map.dart';
import 'package:app_comunicacion_caa/core/database/models/perfil_nino.dart';
import 'package:app_comunicacion_caa/core/theme/app_theme.dart';
import 'package:app_comunicacion_caa/features/admin/application/profile_contents.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/screens/administrador_screen.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/screens/retired_folders_screen.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/widgets/delete_profile_section.dart';
import 'package:app_comunicacion_caa/features/backup/application/backup_service.dart';
import 'package:app_comunicacion_caa/features/backup/data/backup_files.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/features/onboarding/presentation/screens/seleccion_perfil_screen.dart';
import 'package:app_comunicacion_caa/shared/models/pictograma.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'package:app_comunicacion_caa/shared/widgets/bundled_pictogram.dart';
import 'support/fakes.dart';

Tablero board(int id, String name) => Tablero()
  ..id = id
  ..nombre = name;

class FakeContents extends ProfileContents {
  List<RetiredFolderContents> folders;
  ProfileSummary info;
  bool failing = false;
  final log = <String>[];
  FakeContents(
    super.repository, {
    this.folders = const [],
    this.info = const ProfileSummary(
      boards: 4,
      pictures: 57,
      retiredFolders: 0,
      otherProfiles: 1,
    ),
  });
  void _do(String entry) {
    log.add(entry);
    if (failing) throw StateError('fallo');
  }

  @override
  Future<List<RetiredFolderContents>> retiredFolders(
    PerfilNino profile,
  ) async => folders;
  @override
  Future<void> retire(PerfilNino profile, Pictograma picture) async {
    _do('retirar ${picture.texto}');
    final fake = repository as FakeRepository;
    fake.pictures[10]!.removeWhere((p) => p.id == picture.id);
    folders = [
      RetiredFolderContents(
        RetiredFolder(
          picture.abreTableroDestino.value!,
          picture: picture,
          owner: 1,
          home: fake.boards[10],
        ),
        2,
        const ['Pan', 'Arroz'],
      ),
    ];
  }

  @override
  Future<Tablero> recover(PerfilNino profile, RetiredFolder folder) async {
    _do('recuperar ${folder.board.nombre}');
    folders = [
      for (final f in folders)
        if (!f.folder.isSame(folder)) f,
    ];
    return folder.home ?? board(10, 'Principal');
  }

  @override
  Future<void> deleteFolder(PerfilNino profile, RetiredFolder folder) async {
    _do('borrar ${folder.board.nombre}');
    folders = [
      for (final f in folders)
        if (!f.folder.isSame(folder)) f,
    ];
  }

  @override
  Future<ProfileSummary> summary(PerfilNino profile) async => info;
  @override
  Future<void> deleteProfile(PerfilNino profile) async {
    _do('borrar perfil ${profile.nombre}');
    (repository as FakeRepository).profiles.clear();
  }
}

class FakeBackup extends BackupService {
  int restores = 0;
  FakeBackup(super.repository);
  @override
  Future<BackupFile> create() async =>
      BackupFile(Uint8List.fromList([1]), 'copia.zip', 1, 0);
  @override
  BackupContents read(Uint8List bytes) =>
      throw const BackupException('Este archivo no es una copia.');
}

class FakeFiles implements BackupFiles {
  bool accept = true;
  int saves = 0;
  @override
  Future<bool> save(Uint8List bytes, String name) async {
    saves++;
    return accept;
  }

  @override
  Future<Uint8List?> open() async => accept ? Uint8List(1) : null;
}

const scenarios = [
  (name: 'telefono', size: Size(390, 844), scale: 1.0),
  (name: 'telefono-texto-ampliado', size: Size(390, 844), scale: 2.0),
  (name: 'telefono-horizontal', size: Size(844, 390), scale: 1.0),
  (name: 'tablet-horizontal', size: Size(961, 601), scale: 1.0),
  (name: 'tablet-vertical', size: Size(601, 961), scale: 1.0),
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
  setUp(() => FlutterSecureStorage.setMockInitialValues({'ADMIN_PIN': '4826'}));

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
  void resize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> photograph(WidgetTester tester, String name) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('.artifacts/profile-qa/$name.png');
      await file.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> press(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> accessible(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  String symbol(int id) => File('assets/pictograms/$id.png').absolute.path;

  FakeRepository repository() {
    final root = board(10, 'Principal de prueba'), food = board(20, 'Comida');
    return FakeRepository(
      {10: root, 20: food},
      {
        10: [
          picture(1, 'Agua', path: symbol(32464)),
          picture(2, 'Comida', path: symbol(32464))
            ..abreTableroDestino.value = food,
        ],
        20: [picture(3, 'Pan'), picture(4, 'Arroz')],
      },
      [sampleProfile()],
    );
  }

  List<RetiredFolderContents> three() => [
    RetiredFolderContents(
      RetiredFolder(
        board(20, 'Comida'),
        picture: picture(2, 'Comida', path: symbol(32464)),
        owner: 1,
        home: board(10, 'Principal de prueba'),
      ),
      9,
      const ['Pan', 'Arroz', 'Pollo', 'Sopa'],
    ),
    RetiredFolderContents(
      RetiredFolder(
        board(21, 'Parque'),
        picture: picture(5, 'Parque'),
        owner: 1,
      ),
      1,
      const ['Columpio'],
    ),
    RetiredFolderContents(RetiredFolder(board(22, 'Conversación')), 8, const [
      'Hola',
      'Adiós',
      'Gracias',
      'Por favor',
    ]),
  ];

  /// La administración lee y escribe archivos de verdad: cada paso necesita una
  /// vuelta de los dos relojes.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<FakeContents> openAdmin(
    WidgetTester tester,
    FakeRepository repo,
  ) async {
    final folder = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('tuki_admin_'),
    ))!;
    addTearDown(() => folder.delete(recursive: true));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
    await tester.runAsync(
      () => DayStore(directory: folder).save(
        1,
        const DayAgenda().addPlan(
          const DayPlan(
            name: 'Colegio',
            steps: [DayStep(text: 'Pan', picture: 3)],
          ),
        ),
      ),
    );
    final contents = FakeContents(repo);
    await tester.pumpWidget(
      app(
        AdministradorScreen(
          isarRepository: repo,
          perfilNino: sampleProfile(),
          contents: contents,
        ),
      ),
    );
    await settle(tester);
    return contents;
  }

  testWidgets('retirar y recuperar una carpeta, y borrar el perfil', (
    tester,
  ) async {
    resize(tester, const Size(961, 901));
    final contents = await openAdmin(tester, repository());
    expect(find.textContaining('Carpetas retiradas'), findsNothing);
    Future<void> go(Finder finder) async {
      await tester.tap(finder);
      await settle(tester);
    }

    await go(find.text('Retirar').last);
    expect(find.text('Retirar la carpeta Comida'), findsOneWidget);
    expect(find.textContaining('las 2 casillas'), findsOneWidget);
    expect(find.textContaining('No se borra nada'), findsOneWidget);
    expect(find.textContaining('En «Mi día»'), findsOneWidget);
    await photograph(tester, 'retirar-carpeta');
    await go(find.text('Conservar'));
    expect(contents.log, isEmpty);

    // Una palabra suelta sí se borra, y lo dice.
    await go(find.text('Retirar').first);
    expect(find.text('Retirar Agua'), findsOneWidget);
    expect(find.textContaining('se borrarán'), findsOneWidget);
    await go(find.text('Conservar'));

    await go(find.text('Retirar').last);
    await go(find.widgetWithText(FilledButton, 'Retirar'));
    expect(contents.log, ['retirar Comida']);
    expect(find.text('2. Comida'), findsNothing);
    await photograph(tester, 'administrar');

    await go(find.text('Carpetas retiradas (1)'));
    await go(find.text('Recuperar'));
    expect(contents.log.last, 'recuperar Comida');
    expect(find.textContaining('otra vez en su sitio'), findsOneWidget);
    expect(find.text('No hay carpetas retiradas.'), findsOneWidget);
    await go(find.byType(BackButton));
    expect(find.textContaining('Carpetas retiradas'), findsNothing);

    // Y desde Copia y PIN se borra el perfil entero.
    await tester.tap(find.text('Copia y PIN'));
    await settle(tester);
    await photograph(tester, 'copia-y-pin');
    await tester.tap(find.text('Borrar el perfil de Perfil de prueba'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '4826');
    await tester.pump();
    await tester.tap(find.text('Borrar perfil'));
    await settle(tester);
    expect(contents.log.last, 'borrar perfil Perfil de prueba');
    expect(find.byType(AdministradorScreen), findsNothing);
    expect(find.text('No hay ningún perfil'), findsOneWidget);
    expect(
      find.text('Se borró el perfil de Perfil de prueba.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  for (final scenario in scenarios) {
    testWidgets('carpetas retiradas: ${scenario.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      resize(tester, scenario.size);
      final contents = FakeContents(repository(), folders: three());
      await tester.pumpWidget(
        app(
          RetiredFoldersScreen(profile: sampleProfile(), contents: contents),
          scenario.scale,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await accessible(tester);
      await photograph(tester, 'carpetas-${scenario.name}');
      await tester.scrollUntilVisible(
        find.textContaining('No se sabe de qué perfil era'),
        200,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('borrar un perfil: ${scenario.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      resize(tester, scenario.size);
      final repo = repository();
      final contents = FakeContents(
        repo,
        info: const ProfileSummary(
          boards: 4,
          pictures: 57,
          retiredFolders: 2,
          otherProfiles: 0,
        ),
      );
      final files = FakeFiles();
      var deleted = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: ListView(
              children: [
                DeleteProfileSection(
                  profile: sampleProfile(),
                  contents: contents,
                  backup: FakeBackup(repo),
                  files: files,
                  security: FakeSecurity(),
                  onDeleted: () => deleted++,
                ),
              ],
            ),
          ),
          scenario.scale,
        ),
      );
      await tester.pumpAndSettle();
      await press(tester, 'Borrar el perfil de Perfil de prueba');
      expect(
        find.textContaining('sus 4 tableros, con 57 casillas'),
        findsOneWidget,
      );
      expect(find.textContaining('Es el único perfil'), findsOneWidget);
      expect(find.textContaining('no van en la copia'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await accessible(tester);
      await photograph(tester, 'borrar-${scenario.name}');

      // Sin PIN no se puede; con otro PIN, tampoco.
      final button = find.widgetWithText(FilledButton, 'Borrar perfil');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '1111');
      await tester.pumpAndSettle();
      await press(tester, 'Borrar perfil');
      expect(find.textContaining('No se borró nada'), findsOneWidget);
      expect(contents.log, isEmpty);

      files.accept = false;
      await press(tester, 'Guardar antes una copia');
      expect(find.textContaining('Copia cancelada'), findsOneWidget);
      files.accept = true;
      await press(tester, 'Guardar antes una copia');
      expect(find.textContaining('Copia guardada'), findsOneWidget);
      expect(files.saves, 2);

      // Un fallo se cuenta y permite reintentar.
      contents.failing = true;
      await tester.enterText(find.byType(TextField), '4826');
      await tester.pumpAndSettle();
      await press(tester, 'Borrar perfil');
      expect(find.textContaining('No se pudo borrar'), findsOneWidget);
      expect(deleted, 0);
      contents.failing = false;
      await press(tester, 'Borrar perfil');
      expect(deleted, 1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('conservar no borra, y solo avisa de lo que hay', (tester) async {
    final repo = repository(), contents = FakeContents(repo);
    await tester.pumpWidget(
      app(
        Scaffold(
          body: DeleteProfileSection(
            profile: sampleProfile(),
            contents: contents,
            backup: FakeBackup(repo),
            files: FakeFiles(),
            security: FakeSecurity(),
            onDeleted: () => fail('no se borró'),
          ),
        ),
      ),
    );
    await press(tester, 'Borrar el perfil de Perfil de prueba');
    expect(find.textContaining('Es el único perfil'), findsNothing);
    expect(find.textContaining('carpetas retiradas'), findsNothing);
    await press(tester, 'Conservar');
    expect(contents.log, isEmpty);
  });

  testWidgets('borrar una carpeta para siempre pide confirmarlo', (
    tester,
  ) async {
    final contents = FakeContents(repository(), folders: three());
    await tester.pumpWidget(
      app(RetiredFoldersScreen(profile: sampleProfile(), contents: contents)),
    );
    await tester.pumpAndSettle();
    final delete = find.text('Borrar para siempre').first;
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.textContaining('9 casillas, con sus fotos'), findsOneWidget);
    await press(tester, 'Conservar');
    expect(contents.log, isEmpty);

    contents.failing = true;
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await press(tester, 'Borrar para siempre');
    expect(find.textContaining('Sigue guardada aquí'), findsOneWidget);
    contents.failing = false;
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await press(tester, 'Borrar para siempre');
    expect(find.text('«Comida» se borró.'), findsOneWidget);
    expect(find.text('Comida'), findsNothing);
  });

  testWidgets('sin perfiles se puede restaurar una copia, con PIN', (
    tester,
  ) async {
    resize(tester, const Size(961, 601));
    final repo = repository();
    final profiles = [...repo.profiles];
    repo.profiles.clear();
    final files = FakeFiles();
    Widget screen() => app(
      SeleccionPerfilScreen(
        key: UniqueKey(),
        isarRepository: repo,
        securityService: FakeSecurity(),
        backup: FakeBackup(repo),
        files: files,
      ),
    );
    const restore = 'Restaurar una copia · acceso de adulto';
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('No hay ningún perfil'), findsOneWidget);
    await photograph(tester, 'sin-perfiles');
    await press(tester, restore);
    await press(tester, 'Volver al comunicador');
    expect(find.textContaining('no es una copia'), findsNothing);
    await press(tester, restore);
    await tester.enterText(find.byType(TextField), '4826');
    await press(tester, 'Entrar');
    expect(find.text('Este archivo no es una copia.'), findsOneWidget);

    repo.profiles.addAll(profiles);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('¿Quién va a comunicarse?'), findsOneWidget);
    expect(find.text(restore), findsNothing);
  });
}
