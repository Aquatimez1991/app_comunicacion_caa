import 'package:flutter/material.dart';
import '../../../../core/database/isar_repository.dart';
import '../../../../core/database/models/config_app.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/preferences/profile_settings.dart';
import '../../../../core/preferences/profile_settings_store.dart';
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
  final _alias = TextEditingController();
  final _tutor = TextEditingController();
  PerfilNino? _created;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _alias.dispose();
    _tutor.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_alias.text.trim().isEmpty) {
      setState(
        () => _error = 'Escribe un nombre o alias para reconocer el perfil.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      widget.config.nombreTutor = _tutor.text.trim();
      widget.config.isFirstRun = false;
      final profile = _created ??= await widget.isarRepository.crearPerfil(
        _alias.text.trim(),
        null,
        null,
        true,
        '#B0F2B6',
        config: widget.config,
      );
      await ProfileSettingsStore.instance.save(
        profile.id,
        const ProfileSettings(
          legacyLayout: false,
          legacyVoice: false,
          uppercase: false,
        ),
      );
      if (!mounted) return;
      if (widget.ninoActual < widget.totalNinos) {
        Navigator.pushReplacement(
          context,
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
      } else if (!widget.hasPin) {
        Navigator.pushReplacement(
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
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => SeleccionPerfilScreen(
              isarRepository: widget.isarRepository,
              securityService: widget.securityService,
            ),
          ),
          (_) => false,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No se pudo terminar la configuración. Puedes reintentar.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Crear perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Un espacio para su comunicación',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text('Perfil ${widget.ninoActual} de ${widget.totalNinos}'),
            const SizedBox(height: 12),
            const Text(
              'Después podrás elegir un tablero por defecto, revisar sus símbolos o construirlo a su modo. '
              'No se necesita registrar un diagnóstico.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _alias,
              enabled: !_busy && _created == null,
              decoration: const InputDecoration(
                labelText: 'Nombre o alias del perfil',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _tutor,
              enabled: !_busy && _created == null,
              decoration: const InputDecoration(
                labelText: 'Nombre del adulto (opcional)',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'La voz y los apoyos visuales se pueden escuchar y previsualizar desde Preferencias.',
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(liveRegion: true, child: Text(_error!)),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(
                _busy
                    ? 'Guardando…'
                    : widget.ninoActual < widget.totalNinos
                    ? 'Crear y continuar'
                    : widget.hasPin
                    ? 'Crear perfil'
                    : 'Crear y configurar PIN',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
