import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'core/database/isar_repository.dart';
import 'core/security/security_service.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // El bloqueo se aplica al entrar en el tablero, según el perfil del adulto.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // 3. Inicializar Repositorio de BD
  final isarRepo = IsarRepository();
  await isarRepo.init();

  // 4. Inicializar Servicio de Seguridad y verificar estado
  final securityService = SecurityService();
  final hasPin = await securityService.isPinConfigured();

  runApp(
    MyApp(
      isarRepository: isarRepo,
      securityService: securityService,
      hasPin: hasPin,
    ),
  );
}

class MyApp extends StatelessWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;
  final bool hasPin;

  const MyApp({
    super.key,
    required this.isarRepository,
    required this.securityService,
    required this.hasPin,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tuki Tuki',
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SplashScreen(
        isarRepository: isarRepository,
        securityService: securityService,
        hasPin: hasPin,
      ),
    );
  }
}
