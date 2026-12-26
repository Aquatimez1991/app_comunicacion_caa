import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/models/perfil_nino.dart';
import '../../../../core/security/security_service.dart';
import '../../../backup/application/backup_service.dart';
import '../../../backup/data/backup_files.dart';
import '../../application/profile_contents.dart';

/// Borrar el perfil abierto: explica qué se pierde, ofrece una copia y pide el
/// PIN otra vez.
class DeleteProfileSection extends StatelessWidget {
  final PerfilNino profile;
  final ProfileContents contents;
  final BackupService backup;
  final BackupFiles files;
  final SecurityService security;
  final bool enabled;
  final VoidCallback onDeleted;
  const DeleteProfileSection({
    super.key,
    required this.profile,
    required this.contents,
    required this.backup,
    required this.security,
    required this.onDeleted,
    this.files = const AndroidBackupFiles(),
    this.enabled = true,
  });

  Future<void> _open(BuildContext context) async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteProfileDialog(this),
    );
    if (deleted == true) onDeleted();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Borrar este perfil',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      Text(
        'Quita de este dispositivo a ${profile.nombre} y todo lo suyo. '
        'Antes podrás guardar una copia.',
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: enabled ? () => _open(context) : null,
        icon: const Icon(Icons.delete_outline),
        label: Text('Borrar el perfil de ${profile.nombre}'),
      ),
    ],
  );
}

class _DeleteProfileDialog extends StatefulWidget {
  final DeleteProfileSection section;
  const _DeleteProfileDialog(this.section);
  @override
  State<_DeleteProfileDialog> createState() => _DeleteProfileDialogState();
}

class _DeleteProfileDialogState extends State<_DeleteProfileDialog> {
  static const _danger = Color(0xFF8D3029);
  final _pin = TextEditingController();
  ProfileSummary? _summary;
  bool _busy = false;
  String? _copy, _error;

  PerfilNino get _profile => widget.section.profile;

  @override
  void initState() {
    super.initState();
    _pin.addListener(() => setState(() => _error = null));
    _load();
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final summary = await widget.section.contents.summary(_profile);
      if (mounted) setState(() => _summary = summary);
    } catch (_) {
      // El detalle es una ayuda; sin él, el aviso sigue siendo completo.
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _copy = null;
    });
    String message;
    try {
      final copy = await widget.section.backup.create();
      message = await widget.section.files.save(copy.bytes, copy.name)
          ? 'Copia guardada. Pásala también a otro dispositivo.'
          : 'Copia cancelada. No se guardó ningún archivo.';
    } on BackupException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'No se pudo guardar la copia.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _copy = message;
      });
    }
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String error;
    try {
      if (await widget.section.security.verifyPin(_pin.text.trim())) {
        await widget.section.contents.deleteProfile(_profile);
        if (mounted) Navigator.pop(context, true);
        return;
      }
      error = 'PIN incorrecto. No se borró nada.';
    } catch (_) {
      error = 'No se pudo borrar el perfil. Puedes reintentar.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  String _what() {
    final summary = _summary;
    final boards = summary == null
        ? 'sus tableros'
        : '${summary.boards == 1 ? 'su tablero' : 'sus ${summary.boards} tableros'}, '
              'con ${summary.pictures == 1 ? '1 casilla' : '${summary.pictures} casillas'}';
    return 'Se borrarán $boards, sus fotos y voces grabadas, «Mi día» y sus preferencias. '
        'No se puede deshacer.';
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text('Borrar el perfil de ${_profile.nombre}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_what()),
              if (summary != null && summary.otherProfiles == 0) ...[
                const SizedBox(height: 12),
                const Text(
                  'Es el único perfil: no habrá tablero para comunicarse hasta que crees otro '
                  'o restaures una copia.',
                ),
              ],
              if (summary != null && summary.retiredFolders > 0) ...[
                const SizedBox(height: 12),
                const Text(
                  'También se borrarán sus carpetas retiradas, que no van en la copia. '
                  'Si quieres guardar alguna, recupérala antes.',
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_alt),
                label: const Text('Guardar antes una copia'),
              ),
              if (_copy != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(liveRegion: true, child: Text(_copy!)),
                ),
              const SizedBox(height: 20),
              TextField(
                controller: _pin,
                enabled: !_busy,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'PIN de administración',
                  helperText: 'Escríbelo para confirmar.',
                  errorText: _error,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
            ),
            onPressed: _busy || _pin.text.isEmpty ? null : _delete,
            child: const Text('Borrar perfil'),
          ),
        ],
      ),
    );
  }
}
