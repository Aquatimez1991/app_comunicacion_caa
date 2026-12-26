import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_comunicacion_caa/core/database/models/config_app.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings.dart';
import 'package:app_comunicacion_caa/core/preferences/profile_settings_store.dart';
import 'package:app_comunicacion_caa/core/security/admin_gate.dart';
import 'package:app_comunicacion_caa/core/security/security_service.dart';
import 'package:app_comunicacion_caa/core/theme/app_theme.dart';
import 'package:app_comunicacion_caa/features/admin/presentation/widgets/adult_safety_panel.dart';
import 'package:app_comunicacion_caa/features/backup/application/backup_service.dart';
import 'package:app_comunicacion_caa/features/backup/data/backup_files.dart';
import 'package:app_comunicacion_caa/features/my_day/data/day_store.dart';
import 'package:app_comunicacion_caa/features/my_day/domain/day_agenda.dart';
import 'package:app_comunicacion_caa/features/onboarding/presentation/screens/setup_cantidad_ninos_screen.dart';
import 'package:app_comunicacion_caa/shared/models/tablero.dart';
import 'support/fakes.dart';

class MemoryStore extends ProfileSettingsStore {
  @override
  Future<ProfileSettings> load(int profileId) async => const ProfileSettings();
}

class MemoryDays extends DayStore {
  @override
  Future<DayAgenda> load(int profileId) async => const DayAgenda();
}

class FakeFiles implements BackupFiles {
  Uint8List? content;
  bool accept = true;
  int saves = 0;
  @override
  Future<bool> save(Uint8List bytes, String name) async {
    saves++;
    if (accept) content = bytes;
    return accept;
  }

  @override
  Future<Uint8List?> open() async => accept ? content : null;
}

class FakeBackup extends BackupService {
  int restores = 0;
  FakeBackup()
    : super(
        FakeRepository(
          {
            10: Tablero()
              ..id = 10
              ..nombre = 'Inicio',
          },
          {
            10: [picture(1, 'Agua'), picture(2, 'Pan')],
          },
          [sampleProfile()],
        ),
        settingsStore: MemoryStore(),
        dayStore: MemoryDays(),
      );
  @override
  Future<RestoreResult> restore(BackupContents contents) async {
    restores++;
    return RestoreResult([sampleProfile()], const []);
  }
}

Widget app(Widget home) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('es'),
  supportedLocales: const [Locale('es')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

Future<void> press(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final security = SecurityService();
  setUp(() => FlutterSecureStorage.setMockInitialValues({'ADMIN_PIN': '4826'}));

  test(
    'el código admite copia a mano y crear otro invalida el anterior',
    () async {
      expect(await security.getRecoveryCode(), isNull);
      expect(await security.verifyRecoveryCode(''), isFalse);
      final first = await security.createRecoveryCode();
      expect(
        first,
        matches(RegExp(r'^[A-HJKMNP-Z2-9]{4}-[A-HJKMNP-Z2-9]{4}$')),
      );
      expect(
        await security.verifyRecoveryCode(
          ' ${first.toLowerCase().replaceAll('-', ' ')} ',
        ),
        isTrue,
      );
      expect(await security.verifyRecoveryCode(''), isFalse);
      final second = await security.createRecoveryCode();
      expect(second, isNot(first));
      expect(await security.verifyRecoveryCode(first), isFalse);
      expect(await security.verifyPin('4826'), isTrue);
    },
  );

  Future<List<bool>> openGate(WidgetTester tester) async {
    final results = <bool>[];
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                results.add(await requestAdminAccess(context, security)),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await press(tester, 'abrir');
    await press(tester, 'Olvidé el PIN');
    return results;
  }

  testWidgets('olvidar el PIN: el código crea otro, entra y se renueva', (
    tester,
  ) async {
    final code = await security.createRecoveryCode();
    final results = await openGate(tester);
    Future<void> fill(String proof, String pin, String confirm) async {
      await tester.enterText(
        find.widgetWithText(TextField, 'Código de recuperación'),
        proof,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'PIN nuevo (4 a 6 números)'),
        pin,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Repite el PIN nuevo'),
        confirm,
      );
      await press(tester, 'Guardar PIN nuevo');
    }

    await fill('AAAA-AAAA', '1357', '1357');
    expect(find.textContaining('El código no coincide'), findsOneWidget);
    await fill(code, '12', '12');
    expect(find.textContaining('de 4 a 6'), findsWidgets);
    await fill(code, '1357', '1358');
    expect(find.textContaining('no coinciden'), findsOneWidget);
    expect(await security.verifyPin('4826'), isTrue);

    await fill(code, '1357', '1357');
    final renewed = (await security.getRecoveryCode())!;
    expect(renewed, isNot(code));
    expect(find.text(renewed), findsOneWidget);
    expect(results, isEmpty);
    await press(tester, 'Ya lo anoté');
    expect(results, [true]);
    expect(await security.verifyPin('1357'), isTrue);
    expect(await security.verifyPin('4826'), isFalse);
  });

  testWidgets('sin código creado se explica la salida y no se abre nada', (
    tester,
  ) async {
    final results = await openGate(tester);
    expect(find.textContaining('todavía no se creó'), findsOneWidget);
    expect(find.text('Guardar PIN nuevo'), findsNothing);
    await press(tester, 'Entendido');
    await press(tester, 'Volver al comunicador');
    expect(results, [false]);
  });

  testWidgets(
    'el panel cambia el PIN solo con el PIN actual y crea el código',
    (tester) async {
      await tester.pumpWidget(
        app(
          Scaffold(
            body: AdultSafetyPanel(
              backup: FakeBackup(),
              files: FakeFiles(),
              security: security,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Aún no tienes código de recuperación'),
        findsOneWidget,
      );
      await press(tester, 'Crear código de recuperación');
      final code = (await security.getRecoveryCode())!;
      expect(find.text(code), findsOneWidget);
      await press(tester, 'Ya lo anoté');
      await press(tester, 'Ver código de recuperación');
      expect(find.text(code), findsOneWidget, reason: 'verlo no lo cambia');
      await press(tester, 'Ya lo anoté');

      await press(tester, 'Cambiar PIN');
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '0000');
      await tester.enterText(fields.at(1), '1357');
      await tester.enterText(fields.at(2), '1357');
      await press(tester, 'Guardar PIN nuevo');
      expect(find.textContaining('PIN actual no es correcto'), findsOneWidget);
      expect(await security.verifyPin('4826'), isTrue);
      await tester.enterText(fields.at(0), '4826');
      await press(tester, 'Guardar PIN nuevo');
      expect(find.text('PIN cambiado.'), findsOneWidget);
      expect(await security.verifyPin('1357'), isTrue);
      expect(await security.getRecoveryCode(), code);
    },
  );

  testWidgets('guardar, cancelar y restaurar informan de lo que ocurrió', (
    tester,
  ) async {
    final files = FakeFiles()..accept = false;
    final backup = FakeBackup();
    final busy = <bool>[];
    await tester.pumpWidget(
      app(
        Scaffold(
          body: AdultSafetyPanel(
            backup: backup,
            files: files,
            security: security,
            onBusyChanged: busy.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await press(tester, 'Guardar copia');
    expect(find.textContaining('Copia cancelada'), findsOneWidget);
    files.accept = true;
    await press(tester, 'Guardar copia');
    expect(
      find.text(
        'Copia guardada con 1 perfil. 2 casillas no tenían imagen en este dispositivo.',
      ),
      findsOneWidget,
    );
    await press(tester, 'Restaurar copia');
    expect(find.text('• Perfil de prueba: 2 casillas'), findsOneWidget);
    await press(tester, 'Cancelar');
    expect(backup.restores, 0);
    await press(tester, 'Restaurar copia');
    await press(tester, 'Restaurar');
    expect(backup.restores, 1);
    expect(find.textContaining('Perfiles añadidos'), findsOneWidget);
    files.content = Uint8List.fromList([1, 2, 3]);
    await press(tester, 'Restaurar copia');
    expect(find.textContaining('no es una copia de Tuki Tuki'), findsOneWidget);
    expect(backup.restores, 1);
    expect(busy.last, isFalse);
  });

  testWidgets('en una tablet nueva se restaura y después se pide crear PIN', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final backup = FakeBackup();
    final files = FakeFiles()..content = (await backup.create()).bytes;
    await tester.pumpWidget(
      app(
        SetupCantidadNinosScreen(
          isarRepository: backup.repository,
          config: ConfigApp(),
          securityService: security,
          hasPin: false,
          backup: backup,
          files: files,
        ),
      ),
    );
    await press(tester, 'Restaurar una copia');
    await press(tester, 'Restaurar');
    expect(find.text('Establecer PIN de Administrador'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), '2468');
    await tester.enterText(find.byType(TextField).at(1), '2468');
    await press(tester, 'GUARDAR Y CONTINUAR');
    expect(find.text((await security.getRecoveryCode())!), findsOneWidget);
    await press(tester, 'Ya lo anoté');
    expect(find.text('¿Quién va a comunicarse?'), findsOneWidget);
    expect(await security.verifyPin('2468'), isTrue);
  });
}
