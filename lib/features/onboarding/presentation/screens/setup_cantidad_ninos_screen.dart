import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/config_app.dart';
import '../../../../core/security/security_service.dart';
import 'onboarding_screen.dart';

class SetupCantidadNinosScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final ConfigApp config;
  final SecurityService securityService;
  final bool hasPin;

  const SetupCantidadNinosScreen({
    super.key,
    required this.isarRepository,
    required this.config,
    required this.securityService,
    required this.hasPin,
  });

  @override
  State<SetupCantidadNinosScreen> createState() => _SetupCantidadNinosScreenState();
}

class _SetupCantidadNinosScreenState extends State<SetupCantidadNinosScreen> {
  int _cantidad = 1;

  void _continuar() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OnboardingScreen(
          isarRepository: widget.isarRepository,
          config: widget.config,
          securityService: widget.securityService,
          hasPin: widget.hasPin,
          totalNinos: _cantidad,
          ninoActual: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Configuración Inicial'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.family_restroom, size: 80, color: Colors.blue[300]),
              const SizedBox(height: 24),
              const Text(
                '¡Bienvenido!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                '¿Cuántos niños usarán este comunicador?',
                style: TextStyle(fontSize: 18, color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _cantidad > 1 ? () => setState(() => _cantidad--) : null,
                    icon: const Icon(Icons.remove_circle_outline, size: 48),
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 24),
                  Text(
                    '$_cantidad',
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    onPressed: _cantidad < 10 ? () => setState(() => _cantidad++) : null,
                    icon: const Icon(Icons.add_circle_outline, size: 48),
                    color: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 64),
              ElevatedButton(
                onPressed: _continuar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green[600],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('COMENZAR', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }
}
