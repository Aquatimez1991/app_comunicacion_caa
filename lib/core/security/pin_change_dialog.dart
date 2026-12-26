import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'security_service.dart';

/// Cómo demuestra el adulto que puede cambiar el PIN.
enum PinProof { currentPin, recoveryCode }

/// Devuelve `true` si el PIN cambió. Al usar el código de recuperación, este se
/// renueva y se muestra el nuevo.
Future<bool> changeAdminPin(
  BuildContext context,
  SecurityService security,
  PinProof proof,
) async {
  final changed =
      await showDialog<bool>(
        context: context,
        builder: (_) => _PinChangeDialog(security: security, proof: proof),
      ) ??
      false;
  if (changed && proof == PinProof.recoveryCode) {
    String? code;
    try {
      code = await security.createRecoveryCode();
    } catch (_) {
      // El código usado sigue vigente y se puede consultar desde Copia y PIN.
    }
    if (code != null && context.mounted) await showRecoveryCode(context, code);
  }
  return changed;
}

Future<void> showRecoveryCode(
  BuildContext context,
  String code,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => AlertDialog(
    scrollable: true,
    title: const Text('Tu código de recuperación'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Si olvidas el PIN, este código te permite crear otro sin perder los tableros.',
        ),
        const SizedBox(height: 16),
        Center(
          child: SelectableText(
            code,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Anótalo fuera de este dispositivo y lejos del alcance del niño. '
          'Puedes volver a verlo en Acceso de adulto → Copia y PIN.',
        ),
      ],
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Ya lo anoté'),
      ),
    ],
  ),
);

class _PinChangeDialog extends StatefulWidget {
  final SecurityService security;
  final PinProof proof;
  const _PinChangeDialog({required this.security, required this.proof});
  @override
  State<_PinChangeDialog> createState() => _PinChangeDialogState();
}

class _PinChangeDialogState extends State<_PinChangeDialog> {
  final _proof = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Nulo mientras se comprueba si existe un código en este dispositivo.
  bool? _available;
  bool get _recovering => widget.proof == PinProof.recoveryCode;

  @override
  void initState() {
    super.initState();
    if (_recovering) {
      _checkCode();
    } else {
      _available = true;
    }
  }

  @override
  void dispose() {
    _proof.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _checkCode() async {
    try {
      final code = await widget.security.getRecoveryCode();
      if (mounted) setState(() => _available = code != null);
    } catch (_) {
      if (mounted) {
        setState(() {
          _available = true;
          _error = 'No se pudo consultar el código guardado.';
        });
      }
    }
  }

  Future<void> _save() async {
    final pin = _pin.text.trim();
    if (!SecurityService.isValidPin(pin)) {
      setState(() => _error = 'El PIN nuevo debe tener de 4 a 6 números.');
      return;
    }
    if (pin != _confirm.text.trim()) {
      setState(() => _error = 'Los dos PIN nuevos no coinciden.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final proof = _proof.text.trim();
      final valid = _recovering
          ? await widget.security.verifyRecoveryCode(proof)
          : await widget.security.verifyPin(proof);
      if (valid) await widget.security.savePin(pin);
      if (!mounted) return;
      if (valid) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _busy = false;
          _error = _recovering
              ? 'El código no coincide. Revisa letras y números.'
              : 'El PIN actual no es correcto.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No se pudo cambiar el PIN. Puedes reintentar.';
        });
      }
    }
  }

  Widget _pinField(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: controller,
      obscureText: true,
      maxLength: 6,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final title = Text(_recovering ? 'Recuperar el acceso' : 'Cambiar PIN');
    if (_available == false) {
      return AlertDialog(
        scrollable: true,
        title: title,
        content: const Text(
          'En este dispositivo todavía no se creó un código de recuperación.\n\n'
          'Prueba con los PIN que sueles usar. Si no aparece, la única salida es borrar los datos '
          'de Tuki Tuki desde los Ajustes de Android: eso elimina los tableros. '
          'Después podrás restaurarlos solo si guardaste una copia de seguridad.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Entendido'),
          ),
        ],
      );
    }
    return AlertDialog(
      scrollable: true,
      title: title,
      content: SizedBox(
        width: 360,
        child: _available == null
            ? const LinearProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_recovering)
                    TextField(
                      controller: _proof,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Código de recuperación',
                        hintText: 'XXXX-XXXX',
                      ),
                    )
                  else
                    _pinField(_proof, 'PIN actual'),
                  _pinField(_pin, 'PIN nuevo (4 a 6 números)'),
                  _pinField(_confirm, 'Repite el PIN nuevo'),
                  if (_error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _busy || _available == null ? null : _save,
          child: Text(_busy ? 'Guardando…' : 'Guardar PIN nuevo'),
        ),
      ],
    );
  }
}
