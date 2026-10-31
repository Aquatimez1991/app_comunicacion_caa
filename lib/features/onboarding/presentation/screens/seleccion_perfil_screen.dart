import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/audio/audio_service.dart';
import '../../../communicator/presentation/screens/comunicador_screen.dart';
import '../../../admin/presentation/screens/administrador_screen.dart';
import 'onboarding_screen.dart';

class SeleccionPerfilScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;

  const SeleccionPerfilScreen({
    super.key,
    required this.isarRepository,
    required this.securityService,
  });

  @override
  State<SeleccionPerfilScreen> createState() => _SeleccionPerfilScreenState();
}

class _SeleccionPerfilScreenState extends State<SeleccionPerfilScreen> {
  List<PerfilNino> _perfiles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarPerfiles();
  }

  Future<void> _cargarPerfiles() async {
    // Si venimos de versiones anteriores, migrar automáticamente
    await widget.isarRepository.migrarDatosAntiguos();

    final perfiles = await widget.isarRepository.obtenerPerfiles();
    if (mounted) {
      setState(() {
        _perfiles = perfiles;
        _isLoading = false;
      });
    }
  }

  Future<void> _seleccionarPerfil(PerfilNino perfil) async {
    // Verificamos si el tablero principal del niño está vacío
    final pics = await widget.isarRepository.obtenerPictogramasPorTablero(perfil.tableroPrincipalId);
    
    if (!mounted) return;

    if (pics.isEmpty) {
      // Es la primera vez que se entra, enviarlo al administrador para autogenerar
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => AdministradorScreen(
            isarRepository: widget.isarRepository,
            perfilNino: perfil,
            esPrimerInicio: true,
          ),
        ),
      );
    } else {
      // Ya tiene tablero generado, ir directo al comunicador
      AudioService().setConfig(perfil);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ComunicadorScreen(
            isarRepository: widget.isarRepository,
            securityService: widget.securityService,
            perfilNino: perfil,
          ),
        ),
      );
    }
  }

  Future<void> _agregarNuevoPerfil() async {
    final hasPin = await widget.securityService.isPinConfigured();
    if (hasPin) {
      // Pedir PIN para agregar otro perfil
      final TextEditingController pinController = TextEditingController();
      bool isVerifying = false;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setStateDialog) {
              return Dialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Verificación de Administrador', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      TextField(
                        controller: pinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Ingresa el PIN', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                          ElevatedButton(
                            onPressed: isVerifying ? null : () async {
                              setStateDialog(() => isVerifying = true);
                              final valid = await widget.securityService.verifyPin(pinController.text.trim());
                              if (valid) {
                                if (context.mounted) Navigator.pop(context);
                                _irAOnboarding();
                              } else {
                                setStateDialog(() => isVerifying = false);
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN Incorrecto'), backgroundColor: Colors.red));
                              }
                            },
                            child: const Text('Verificar'),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              );
            }
          );
        }
      );
    } else {
      _irAOnboarding();
    }
  }

  void _irAOnboarding() async {
    final config = await widget.isarRepository.obtenerConfigApp();
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OnboardingScreen(
            isarRepository: widget.isarRepository,
            config: config,
            securityService: widget.securityService,
            hasPin: true,
          ),
        ),
      );
    }
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40.0),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '¿Quién va a usar el comunicador hoy?',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  
                  Wrap(
                    spacing: 32,
                    runSpacing: 32,
                    alignment: WrapAlignment.center,
                    children: [
                      ..._perfiles.map((perfil) => _buildAvatarPerfil(perfil)),
                      
                      // Botón Agregar Perfil
                      GestureDetector(
                        onTap: _agregarNuevoPerfil,
                        child: Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey[300]!, width: 2),
                              ),
                              child: const Icon(Icons.add, size: 60, color: Colors.grey),
                            ),
                            const SizedBox(height: 16),
                            const Text('Añadir Perfil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPerfil(PerfilNino perfil) {
    return GestureDetector(
      onTap: () => _seleccionarPerfil(perfil),
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: _hexToColor(perfil.avatarHexColor),
              shape: BoxShape.circle,
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
            ),
            child: Icon(perfil.vozFemenina ? Icons.face_3 : Icons.face, size: 80, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          Text(
            perfil.nombre,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }
}
