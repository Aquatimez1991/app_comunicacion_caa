import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/config_app.dart';
import '../../../../core/security/security_service.dart';
import '../../../admin/presentation/screens/pin_setup_screen.dart';
import '../../../backup/application/backup_service.dart';
import '../../../backup/data/backup_files.dart';
import '../../../backup/presentation/restore_flow.dart';
import 'onboarding_screen.dart';
import 'seleccion_perfil_screen.dart';

class SetupCantidadNinosScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final ConfigApp config;
  final SecurityService securityService;
  final bool hasPin;
  final BackupService? backup;
  final BackupFiles files;
  const SetupCantidadNinosScreen({
    super.key,
    required this.isarRepository,
    required this.config,
    required this.securityService,
    required this.hasPin,
    this.backup,
    this.files = const AndroidBackupFiles(),
  });
  @override
  State<SetupCantidadNinosScreen> createState() =>
      _SetupCantidadNinosScreenState();
}

class _SetupCantidadNinosScreenState extends State<SetupCantidadNinosScreen> {
  int _quantity = 1;
  bool _restoring = false;
  String? _message;

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _message = null;
    });
    String? message;
    try {
      final result = await pickAndRestoreBackup(
        context,
        service: widget.backup ?? BackupService(widget.isarRepository),
        files: widget.files,
      );
      if (!mounted) return;
      if (result != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(describeRestore(result))));
        // Una copia nunca trae PIN: el adulto crea uno para este dispositivo.
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => widget.hasPin
                ? SeleccionPerfilScreen(
                    isarRepository: widget.isarRepository,
                    securityService: widget.securityService,
                  )
                : PinSetupScreen(
                    isarRepository: widget.isarRepository,
                    securityService: widget.securityService,
                    perfilNino: result.profiles.first,
                    esPrimerInicio: true,
                  ),
          ),
        );
        return;
      }
    } on BackupException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'No se pudo restaurar la copia. Puedes reintentar.';
    }
    if (mounted) {
      setState(() {
        _restoring = false;
        _message = message;
      });
    }
  }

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
            onPressed: _restoring
                ? null
                : () => Navigator.pushReplacement(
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
          const SizedBox(height: 32),
          const Text('¿Ya usabas Tuki Tuki en otro dispositivo?'),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _restoring ? null : _restore,
            icon: const Icon(Icons.settings_backup_restore),
            label: const Text('Restaurar una copia'),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(liveRegion: true, child: Text(_message!)),
            ),
        ],
      ),
    ),
  );
}
