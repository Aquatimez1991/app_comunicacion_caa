import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum BoardLockMode { none, pinned, locked, unavailable }

class BoardLockStatus {
  final BoardLockMode mode;
  final bool canLockFully;
  const BoardLockStatus({
    this.mode = BoardLockMode.none,
    this.canLockFully = false,
  });
  bool get active =>
      mode == BoardLockMode.locked || mode == BoardLockMode.pinned;
  factory BoardLockStatus.fromMap(Map<Object?, Object?> map) => BoardLockStatus(
    mode: switch (map['mode']) {
      'locked' => BoardLockMode.locked,
      'pinned' => BoardLockMode.pinned,
      _ => BoardLockMode.none,
    },
    canLockFully: map['canLockFully'] == true,
  );
}

abstract class BoardLockBackend {
  Future<BoardLockStatus> status();
  Future<void> start();
  Future<void> stop();
}

class AndroidBoardLockBackend implements BoardLockBackend {
  static const channel = MethodChannel('tuki_tuki/board_lock');
  @override
  Future<BoardLockStatus> status() async {
    final value = await channel.invokeMapMethod<Object?, Object?>('status');
    if (value == null) throw StateError('Sin estado de bloqueo');
    return BoardLockStatus.fromMap(value);
  }

  @override
  Future<void> start() => channel.invokeMethod<void>('start');
  @override
  Future<void> stop() => channel.invokeMethod<void>('stop');
}

/// Serializa entrada/salida: una petición de bloqueo pendiente nunca se ejecuta
/// después de liberar el dispositivo para el adulto.
class BoardLockController extends ChangeNotifier {
  final BoardLockBackend backend;
  BoardLockController({BoardLockBackend? backend})
    : backend = backend ?? AndroidBoardLockBackend();
  BoardLockStatus status = const BoardLockStatus();
  String? error;
  bool requested = false;
  bool _disposed = false;
  Future<void>? _pending;

  Future<void> _run(Future<void> Function() operation) {
    Future<void> perform() async {
      if (_disposed) return;
      try {
        await operation();
        error = null;
      } on MissingPluginException {
        status = const BoardLockStatus(mode: BoardLockMode.unavailable);
        error = 'El bloqueo del dispositivo está disponible en Android.';
      } catch (_) {
        // No conservar un indicador de bloqueo antiguo si no se pudo comprobar.
        status = const BoardLockStatus(mode: BoardLockMode.unavailable);
        error =
            'No se pudo comprobar el bloqueo. Revisa el dispositivo desde Adulto.';
      }
      if (!_disposed) notifyListeners();
    }

    final previous = _pending;
    final next = previous == null ? perform() : previous.then((_) => perform());
    _pending = next;
    return next.whenComplete(() {
      if (identical(_pending, next)) _pending = null;
    });
  }

  Future<void> enter({required bool enabled}) {
    requested = enabled;
    return _run(() async {
      status = await backend.status();
      if (enabled) {
        if (!status.active) await backend.start();
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        if (status.active) await backend.stop();
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
      status = await backend.status();
    });
  }

  /// Solo llamar tras validar el PIN administrativo.
  Future<void> releaseForAdult() {
    requested = false;
    return _run(() async {
      status = await backend.status();
      if (status.active) await backend.stop();
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      status = await backend.status();
    });
  }

  // Consultar no reabre el diálogo de fijación si el adulto lo canceló.
  Future<void> refresh() => _run(() async => status = await backend.status());

  String? get notice {
    if (!requested) return error;
    if (error != null) return error;
    return switch (status.mode) {
      BoardLockMode.locked => null,
      BoardLockMode.pinned =>
        'Pantalla fijada. El bloqueo completo requiere configurar el dispositivo desde Adulto.',
      _ => 'Bloqueo de salida no activo. Pide ayuda a un adulto.',
    };
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
