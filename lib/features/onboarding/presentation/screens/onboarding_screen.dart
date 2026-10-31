import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/config_app.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../../core/security/security_service.dart';
import '../../../admin/presentation/screens/pin_setup_screen.dart';
import 'seleccion_perfil_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final ConfigApp config;
  final SecurityService securityService;
  final bool hasPin;
  final int totalNinos;
  final int ninoActual;

  const OnboardingScreen({
    super.key, 
    required this.isarRepository, 
    required this.config,
    required this.securityService,
    required this.hasPin,
    this.totalNinos = 1,
    this.ninoActual = 1,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nombreNinoController = TextEditingController();
  final _nombreTutorController = TextEditingController();
  final _comidaController = TextEditingController();
  final _actividadController = TextEditingController();
  bool _vozFemenina = true; // Por defecto Niña/Mujer

  @override
  void dispose() {
    _nombreNinoController.dispose();
    _nombreTutorController.dispose();
    _comidaController.dispose();
    _actividadController.dispose();
    super.dispose();
  }

  Future<void> _guardarYContinuar() async {
    final nino = _nombreNinoController.text.trim();
    final tutor = _nombreTutorController.text.trim();
    final comida = _comidaController.text.trim();
    final actividad = _actividadController.text.trim();

    if (nino.isEmpty || tutor.isEmpty || comida.isEmpty || actividad.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor llena todos los campos para crear la mejor plantilla posible.'), backgroundColor: Colors.orange),
      );
      return;
    }

    widget.config.nombreTutor = tutor;
    widget.config.isFirstRun = false;
    await widget.isarRepository.guardarConfigApp(widget.config);
    
    // Crear el perfil del niño
    final nuevoPerfil = await widget.isarRepository.crearPerfil(
      nino, 
      comida, 
      actividad, 
      _vozFemenina, 
      '#B0F2B6' // Color default verde pastel
    );
    
    // Configurar el TTS para el resto de la sesión (se quedará con la voz del último niño por ahora)
    AudioService().setConfig(nuevoPerfil);

    if (widget.ninoActual < widget.totalNinos) {
      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OnboardingScreen(
              isarRepository: widget.isarRepository,
              config: widget.config,
              securityService: widget.securityService,
              hasPin: widget.hasPin,
              totalNinos: widget.totalNinos,
              ninoActual: widget.ninoActual + 1,
            ),
          ),
        );
      }
    } else {
      if (context.mounted) {
        if (widget.hasPin) {
          // Si ya tiene PIN, volver a la pantalla de Selección de Perfil para ver al nuevo niño
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => SeleccionPerfilScreen(
                isarRepository: widget.isarRepository,
                securityService: widget.securityService,
              ),
            ),
            (route) => false,
          );
        } else {
          // Si NO tiene PIN, mandamos a configurarlo por primera vez
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => PinSetupScreen(
                isarRepository: widget.isarRepository,
                securityService: widget.securityService,
                perfilNino: nuevoPerfil, // Pasamos el último
                esPrimerInicio: true,
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('¡Bienvenido!'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.child_care, size: 80, color: Colors.blue[300]),
              const SizedBox(height: 16),
              Text(
                'Personalicemos la experiencia\n(Perfil ${widget.ninoActual} de ${widget.totalNinos})',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Estos datos nos ayudarán a darte mejores sugerencias y construir un tablero base.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              TextField(
                controller: _nombreNinoController,
                decoration: InputDecoration(
                  labelText: 'Nombre del Niño/Niña',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.face),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _nombreTutorController,
                decoration: InputDecoration(
                  labelText: 'Tu Nombre (Padre/Tutor)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _comidaController,
                decoration: InputDecoration(
                  labelText: 'Su comida o bebida favorita (Ej. Jugo)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.restaurant),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _actividadController,
                decoration: InputDecoration(
                  labelText: 'Su actividad o juguete favorito (Ej. Pelota)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.toys),
                ),
              ),
              const SizedBox(height: 32),

              const Text('¿Qué tipo de voz deseas que lea los pictogramas?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _BotonVoz(
                      titulo: 'Niña / Mujer',
                      icono: Icons.girl,
                      color: Colors.pink[300]!,
                      isSelected: _vozFemenina,
                      onTap: () => setState(() => _vozFemenina = true),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _BotonVoz(
                      titulo: 'Niño / Hombre',
                      icono: Icons.boy,
                      color: Colors.blue[400]!,
                      isSelected: !_vozFemenina,
                      onTap: () => setState(() => _vozFemenina = false),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _guardarYContinuar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green[600],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  widget.ninoActual < widget.totalNinos ? 'SIGUIENTE PERFIL' : 'CONFIGURAR SEGURIDAD', 
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonVoz extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _BotonVoz({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.grey[100],
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icono, size: 40, color: isSelected ? color : Colors.grey),
            const SizedBox(height: 8),
            Text(
              titulo,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.grey[700],
              ),
            )
          ],
        ),
      ),
    );
  }
}
