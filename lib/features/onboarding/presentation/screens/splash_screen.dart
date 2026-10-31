import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/security/security_service.dart';
import '../../../admin/presentation/screens/pin_setup_screen.dart';
import 'setup_cantidad_ninos_screen.dart';
import 'seleccion_perfil_screen.dart';

class SplashScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;
  final bool hasPin;
  const SplashScreen({
    super.key,
    required this.isarRepository,
    required this.securityService,
    required this.hasPin,
  });
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;
  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final config = await widget.isarRepository.obtenerConfigApp();
      final profiles = await widget.isarRepository.obtenerPerfiles();
      if (!mounted) return;
      Widget next;
      if (!widget.hasPin && profiles.isNotEmpty) {
        next = PinSetupScreen(
          isarRepository: widget.isarRepository,
          securityService: widget.securityService,
          perfilNino: profiles.first,
          esPrimerInicio: true,
        );
      } else if (config.isFirstRun && profiles.isEmpty) {
        next = SetupCantidadNinosScreen(
          isarRepository: widget.isarRepository,
          securityService: widget.securityService,
          config: config,
          hasPin: widget.hasPin,
        );
      } else {
        next = SeleccionPerfilScreen(
          isarRepository: widget.isarRepository,
          securityService: widget.securityService,
        );
      }
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => next));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo abrir el almacenamiento local.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/tukan_logo.jpg',
                width: 100,
                height: 100,
              ),
              const SizedBox(height: 20),
              const Text('Tuki Tuki', style: TextStyle(fontSize: 32)),
              const SizedBox(height: 16),
              if (_error == null)
                const CircularProgressIndicator(
                  semanticsLabel: 'Abriendo comunicador',
                )
              else ...[
                Text(_error!),
                const SizedBox(height: 12),
                FilledButton(onPressed: _open, child: const Text('Reintentar')),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
