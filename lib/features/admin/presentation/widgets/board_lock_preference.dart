import 'package:flutter/material.dart';
import '../../../../core/security/board_lock.dart';

class BoardLockPreference extends StatefulWidget {
  final bool enabled;
  final ValueChanged<bool>? onChanged;
  final BoardLockBackend? backend;
  const BoardLockPreference({
    super.key,
    required this.enabled,
    required this.onChanged,
    this.backend,
  });
  @override
  State<BoardLockPreference> createState() => _BoardLockPreferenceState();
}

class _BoardLockPreferenceState extends State<BoardLockPreference> {
  late Future<BoardLockStatus> _status;
  @override
  void initState() {
    super.initState();
    _status = _check();
  }

  Future<BoardLockStatus> _check() async {
    try {
      return await (widget.backend ?? AndroidBoardLockBackend()).status();
    } catch (_) {
      return const BoardLockStatus(mode: BoardLockMode.unavailable);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const ValueKey('lock-on-board'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Bloquear salida a otras aplicaciones'),
            subtitle: const Text(
              'Se aplica al guardar y volver al tablero de este niño. El adulto sale con su PIN.',
            ),
            value: widget.enabled,
            onChanged: widget.onChanged,
          ),
          FutureBuilder<BoardLockStatus>(
            future: _status,
            builder: (context, snapshot) {
              final status = snapshot.data;
              final text = status == null
                  ? 'Comprobando el dispositivo…'
                  : status.mode == BoardLockMode.unavailable
                  ? 'No se pudo comprobar la protección. El bloqueo requiere Android.'
                  : status.canLockFully
                  ? 'Dispositivo preparado para bloqueo completo: Inicio, Recientes y otras aplicaciones quedan restringidos durante el tablero.'
                  : 'Este dispositivo permite fijar la pantalla con la confirmación de Android. Esa fijación se puede abandonar con los controles del sistema. Para impedirlo, un adulto debe preparar el equipo como dispositivo dedicado.';
              return Text(text);
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'Desactivar permite usar Inicio y cambiar de aplicación. El acceso a la administración del comunicador sigue protegido con PIN.',
          ),
          TextButton.icon(
            onPressed: () => setState(() => _status = _check()),
            icon: const Icon(Icons.refresh),
            label: const Text('Comprobar protección'),
          ),
        ],
      ),
    ),
  );
}
