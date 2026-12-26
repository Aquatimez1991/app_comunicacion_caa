import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'pin_change_dialog.dart';
import 'security_service.dart';

Future<bool> requestAdminAccess(
  BuildContext context,
  SecurityService security,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _AdminPinDialog(security: security),
    ) ??
    false;

class _AdminPinDialog extends StatefulWidget {
  final SecurityService security;
  const _AdminPinDialog({required this.security});
  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final valid = await widget.security.verifyPin(_controller.text.trim());
      if (!mounted) return;
      if (valid) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _busy = false;
          _error = 'PIN incorrecto. Puedes volver a intentarlo.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'No se pudo verificar el PIN.';
        });
      }
    }
  }

  Future<void> _recover() async {
    final recovered = await changeAdminPin(
      context,
      widget.security,
      PinProof.recoveryCode,
    );
    if (recovered && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Acceso de adulto'),
    content: SizedBox(
      width: 360,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            obscureText: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 6,
            onSubmitted: _busy ? null : (_) => _verify(),
            decoration: InputDecoration(
              labelText: 'PIN de administración',
              errorText: _error,
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _recover,
            child: const Text('Olvidé el PIN'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context, false),
        child: const Text('Volver al comunicador'),
      ),
      FilledButton(
        onPressed: _busy ? null : _verify,
        child: Text(_busy ? 'Verificando…' : 'Entrar'),
      ),
    ],
  );
}
