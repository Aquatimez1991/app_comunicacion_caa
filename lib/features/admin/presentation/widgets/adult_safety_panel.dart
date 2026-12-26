import 'package:flutter/material.dart';
import '../../../../core/security/pin_change_dialog.dart';
import '../../../../core/security/security_service.dart';
import '../../../backup/application/backup_service.dart';
import '../../../backup/data/backup_files.dart';
import '../../../backup/presentation/restore_flow.dart';

/// Copia de seguridad de todos los perfiles y recuperación del acceso adulto.
class AdultSafetyPanel extends StatefulWidget {
  final BackupService backup;
  final BackupFiles files;
  final SecurityService security;
  final ValueChanged<bool>? onBusyChanged;

  /// Sección añadida al final; recibe si se puede usar ahora.
  final Widget Function(bool enabled)? footer;
  const AdultSafetyPanel({
    super.key,
    required this.backup,
    required this.security,
    this.files = const AndroidBackupFiles(),
    this.onBusyChanged,
    this.footer,
  });
  @override
  State<AdultSafetyPanel> createState() => _AdultSafetyPanelState();
}

class _AdultSafetyPanelState extends State<AdultSafetyPanel> {
  bool _busy = false;

  /// Nulo mientras se consulta o si no se pudo leer.
  bool? _hasCode;
  String? _backupMessage, _pinMessage;

  @override
  void initState() {
    super.initState();
    _checkCode();
  }

  Future<void> _checkCode() async {
    try {
      final code = await widget.security.getRecoveryCode();
      if (mounted) setState(() => _hasCode = code != null);
    } catch (_) {
      if (mounted) {
        setState(
          () => _pinMessage = 'No se pudo consultar el código de recuperación.',
        );
      }
    }
  }

  void _setBusy(bool value) {
    if (mounted) setState(() => _busy = value);
    widget.onBusyChanged?.call(value);
  }

  Future<void> _runBackup(Future<String?> Function() action) async {
    setState(() => _backupMessage = null);
    _setBusy(true);
    String? message;
    try {
      message = await action();
    } on BackupException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'No se pudo completar. Tus tableros no cambiaron.';
    }
    if (mounted) setState(() => _backupMessage = message);
    _setBusy(false);
  }

  Future<String?> _save() async {
    final copy = await widget.backup.create();
    if (!await widget.files.save(copy.bytes, copy.name)) {
      return 'Copia cancelada. No se guardó ningún archivo.';
    }
    final missing = copy.withoutImage == 0
        ? ''
        : ' ${copy.withoutImage} casillas no tenían imagen en este dispositivo.';
    return 'Copia guardada con ${copy.profiles} '
        '${copy.profiles == 1 ? 'perfil' : 'perfiles'}.$missing';
  }

  Future<String?> _restore() async {
    final result = await pickAndRestoreBackup(
      context,
      service: widget.backup,
      files: widget.files,
    );
    return result == null
        ? null
        : '${describeRestore(result)} Ábrelos desde Cambiar perfil.';
  }

  Future<void> _changePin() async {
    final changed = await changeAdminPin(
      context,
      widget.security,
      PinProof.currentPin,
    );
    if (changed && mounted) setState(() => _pinMessage = 'PIN cambiado.');
  }

  Future<void> _showCode() async {
    try {
      final code =
          await widget.security.getRecoveryCode() ??
          await widget.security.createRecoveryCode();
      if (!mounted) return;
      setState(() => _hasCode = true);
      await showRecoveryCode(context, code);
    } catch (_) {
      if (mounted) {
        setState(() => _pinMessage = 'No se pudo abrir el código. Reintenta.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.headlineSmall;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Copia de seguridad', style: heading),
        const SizedBox(height: 8),
        const Text(
          'Guarda en un archivo todos los perfiles, tableros, imágenes y preferencias. '
          'Sirve para recuperarlos si el dispositivo se pierde o se cambia.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Guárdalo fuera de este dispositivo y en un lugar privado: contiene los nombres, el '
          'vocabulario, tus fotos y las voces grabadas, sin contraseña. No incluye el PIN, las '
          'carpetas retiradas ni la muestra de la prueba de voz.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : () => _runBackup(_save),
              icon: const Icon(Icons.save_alt),
              label: const Text('Guardar copia'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _runBackup(_restore),
              icon: const Icon(Icons.settings_backup_restore),
              label: const Text('Restaurar copia'),
            ),
          ],
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('Copia en curso…'),
          ),
        if (_backupMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(liveRegion: true, child: Text(_backupMessage!)),
          ),
        const Divider(height: 48),
        Text('PIN de adulto', style: heading),
        const SizedBox(height: 8),
        Text(
          _hasCode == false
              ? 'Aún no tienes código de recuperación. Créalo ahora: sin él, olvidar el PIN '
                    'obliga a borrar los datos de la aplicación.'
              : 'El código de recuperación permite crear otro PIN si lo olvidas.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _showCode,
              icon: const Icon(Icons.key_outlined),
              label: Text(
                _hasCode == false
                    ? 'Crear código de recuperación'
                    : 'Ver código de recuperación',
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _changePin,
              icon: const Icon(Icons.password),
              label: const Text('Cambiar PIN'),
            ),
          ],
        ),
        if (_pinMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(liveRegion: true, child: Text(_pinMessage!)),
          ),
        if (widget.footer case final footer?) ...[
          const Divider(height: 48),
          footer(!_busy),
        ],
      ],
    );
  }
}
