import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kiosk_mode/kiosk_mode.dart';
import 'core/database/isar_repository.dart';
import 'core/security/security_service.dart';
import 'core/utils/logger.dart';
import 'features/onboarding/presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Ocultar barra de notificaciones (Modo Inmersivo)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  
  // 2. Activar Kiosk Mode
  try {
    await startKioskMode();
  } catch (e) {
    AppLogger.error("Kiosk Mode no soportado en esta plataforma", e);
  }

  // 3. Inicializar Repositorio de BD
  final isarRepo = IsarRepository();
  await isarRepo.init();

  // 4. Inicializar Servicio de Seguridad y verificar estado
  final securityService = SecurityService();
  final hasPin = await securityService.isPinConfigured();

  runApp(MyApp(
    isarRepository: isarRepo,
    securityService: securityService,
    hasPin: hasPin,
  ));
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
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4A90E2)),
        useMaterial3: true,
      ),
      home: SplashScreen(
        isarRepository: isarRepository,
        securityService: securityService,
        hasPin: hasPin,
      ),
    );
  }
}
