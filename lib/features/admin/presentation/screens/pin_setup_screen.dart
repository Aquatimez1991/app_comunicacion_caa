import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/security/pin_change_dialog.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import 'administrador_screen.dart';
import '../../../onboarding/presentation/screens/seleccion_perfil_screen.dart';

class PinSetupScreen extends StatefulWidget {
  final SecurityService securityService;
  final IsarRepository isarRepository;
  final PerfilNino perfilNino;
  final bool esPrimerInicio;

  const PinSetupScreen({
    super.key,
    required this.securityService,
    required this.isarRepository,
    required this.perfilNino,
    this.esPrimerInicio = false,
  });

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _guardarPin() async {
    if (_saving) return;
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (!SecurityService.isValidPin(pin)) {
      _mostrarError('El PIN debe tener al menos 4 dígitos numéricos.');
      return;
    }

    if (pin != confirm) {
      _mostrarError('Los PINs ingresados no coinciden.');
      return;
    }

    _saving = true;
    try {
      // Guardar el PIN usando Keystore de forma segura
      await widget.securityService.savePin(pin);
    } catch (_) {
      _saving = false;
      if (mounted) _mostrarError('No se pudo guardar el PIN. Reintenta.');
      return;
    }
    String? code;
    try {
      code = await widget.securityService.createRecoveryCode();
    } catch (_) {
      // El PIN ya es válido; el código se puede crear después en Copia y PIN.
    }
    if (code != null && mounted) await showRecoveryCode(context, code);

    if (mounted) {
      if (widget.esPrimerInicio) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SeleccionPerfilScreen(
              isarRepository: widget.isarRepository,
              securityService: widget.securityService,
            ),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AdministradorScreen(
              isarRepository: widget.isarRepository,
              perfilNino: widget.perfilNino,
            ),
          ),
        );
      }
    }
  }

  void _mostrarError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red[600],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Configuración Inicial')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, size: 80, color: Colors.blueAccent),
              const SizedBox(height: 24),
              const Text(
                'Establecer PIN de Administrador',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Este código numérico se utilizará para evitar que el usuario salga del modo comunicador y para acceder a la gestión de pictogramas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),

              TextField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Nuevo PIN (4 a 6 dígitos)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Confirmar PIN',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _guardarPin,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'GUARDAR Y CONTINUAR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
