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
  State<SetupCantidadNinosScreen> createState() =>
      _SetupCantidadNinosScreenState();
}

class _SetupCantidadNinosScreenState extends State<SetupCantidadNinosScreen> {
  int _quantity = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Configuración inicial')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Bienvenido a Tuki Tuki',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          const Text(
            'Cada perfil conserva su propio tablero y sus preferencias. '
            'Puedes crear uno ahora y añadir otros más adelante.',
          ),
          const SizedBox(height: 24),
          const Text(
            '¿Cuántos perfiles quieres preparar ahora?',
            style: TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Preparar un perfil menos',
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text('$_quantity', style: const TextStyle(fontSize: 32)),
              ),
              IconButton(
                tooltip: 'Preparar un perfil más',
                onPressed: () => setState(() => _quantity++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => OnboardingScreen(
                  isarRepository: widget.isarRepository,
                  config: widget.config,
                  securityService: widget.securityService,
                  hasPin: widget.hasPin,
                  totalNinos: _quantity,
                ),
              ),
            ),
            child: const Text('Preparar perfiles'),
          ),
        ],
      ),
    ),
  );
}
