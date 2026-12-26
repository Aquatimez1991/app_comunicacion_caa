import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/security/admin_gate.dart';
import '../../../communicator/presentation/screens/comunicador_screen.dart';
import '../../../admin/presentation/screens/administrador_screen.dart';
import '../../../admin/presentation/screens/pin_setup_screen.dart';
import '../../../backup/application/backup_service.dart';
import '../../../backup/data/backup_files.dart';
import '../../../backup/presentation/restore_flow.dart';
import 'onboarding_screen.dart';

class SeleccionPerfilScreen extends StatefulWidget {
  final IsarRepository isarRepository;
  final SecurityService securityService;
  final BackupService? backup;
  final BackupFiles files;
  const SeleccionPerfilScreen({
    super.key,
    required this.isarRepository,
    required this.securityService,
    this.backup,
    this.files = const AndroidBackupFiles(),
  });
  @override
  State<SeleccionPerfilScreen> createState() => _SeleccionPerfilScreenState();
}

class _SeleccionPerfilScreenState extends State<SeleccionPerfilScreen> {
  List<PerfilNino> _profiles = [];
  bool _loading = true, _opening = false;
  String? _error, _restored;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await widget.isarRepository.migrarDatosAntiguos();
      final profiles = await widget.isarRepository.obtenerPerfiles();
      if (mounted) {
        setState(() {
          _profiles = profiles;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'No se pudieron recuperar los perfiles.';
        });
      }
    }
  }

  Future<void> _select(PerfilNino profile) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final hasPin = await widget.securityService.isPinConfigured();
      if (!mounted) return;
      if (!hasPin) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PinSetupScreen(
              isarRepository: widget.isarRepository,
              securityService: widget.securityService,
              perfilNino: profile,
              esPrimerInicio: true,
            ),
          ),
        );
        return;
      }
      final pictures = await widget.isarRepository.obtenerPictogramasPorTablero(
        profile.tableroPrincipalId,
      );
      if (!mounted) return;
      if (pictures.isEmpty) {
        final valid = await requestAdminAccess(context, widget.securityService);
        if (!valid || !mounted) return;
        final changeProfile = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => AdministradorScreen(
              isarRepository: widget.isarRepository,
              perfilNino: profile,
              esPrimerInicio: true,
            ),
          ),
        );
        if (!mounted) return;
        final installed = await widget.isarRepository
            .obtenerPictogramasPorTablero(profile.tableroPrincipalId);
        if (!mounted) return;
        if (changeProfile != true && installed.isNotEmpty) {
          _openCommunicator(profile);
        } else {
          await _load();
        }
      } else {
        _openCommunicator(profile);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo abrir este perfil. Puedes reintentar.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _openCommunicator(PerfilNino profile) => Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => ComunicadorScreen(
        isarRepository: widget.isarRepository,
        securityService: widget.securityService,
        perfilNino: profile,
      ),
    ),
  );

  Future<void> _restore() async {
    final hasPin = await widget.securityService.isPinConfigured();
    if (!mounted) return;
    if (hasPin && !await requestAdminAccess(context, widget.securityService)) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _opening = true;
      _restored = null;
    });
    String? message;
    try {
      final result = await pickAndRestoreBackup(
        context,
        service: widget.backup ?? BackupService(widget.isarRepository),
        files: widget.files,
      );
      if (result != null) message = describeRestore(result);
    } on BackupException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'No se pudo restaurar la copia. Puedes reintentar.';
    }
    await _load();
    if (mounted) {
      setState(() {
        _opening = false;
        _restored = message;
      });
    }
  }

  Future<void> _add() async {
    final hasPin = await widget.securityService.isPinConfigured();
    if (!mounted) return;
    if (hasPin) {
      final valid = await requestAdminAccess(context, widget.securityService);
      if (!valid || !mounted) return;
    }
    final config = await widget.isarRepository.obtenerConfigApp();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingScreen(
          isarRepository: widget.isarRepository,
          config: config,
          securityService: widget.securityService,
          hasPin: hasPin,
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tuki Tuki')),
    body: SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  _profiles.isEmpty && _error == null
                      ? 'No hay ningún perfil'
                      : '¿Quién va a comunicarse?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Reintentar')),
                ],
                Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: _profiles.map((profile) {
                    final raw = profile.avatarHexColor.replaceAll('#', '');
                    final color = raw.length == 6
                        ? int.tryParse('FF$raw', radix: 16)
                        : null;
                    return SizedBox(
                      width: 180,
                      child: OutlinedButton(
                        onPressed: _opening ? null : () => _select(profile),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: color == null
                                    ? null
                                    : Color(color),
                                child: const Icon(
                                  Icons.person_outline,
                                  size: 44,
                                  color: Color(0xFF20332F),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                profile.nombre,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_restored != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Semantics(liveRegion: true, child: Text(_restored!)),
                  ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _opening ? null : _add,
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Añadir perfil · acceso de adulto'),
                  ),
                ),
                // Con perfiles, esto está en Copia y PIN.
                if (_profiles.isEmpty && _error == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _opening ? null : _restore,
                      icon: const Icon(Icons.settings_backup_restore),
                      label: const Text(
                        'Restaurar una copia · acceso de adulto',
                      ),
                    ),
                  ),
              ],
            ),
    ),
  );
}
